#!/usr/bin/env python3
"""Lightweight LaTeX manuscript preflight checks for LabKits.

Reads the given .tex files (following \\input, \\include, and \\subfile), ignores
comments, and reports source-level problems that are cheap to catch before a
compile: placeholders, layout hacks, duplicate or unresolved labels, citation
keys missing from the bibliography, and anonymity slips in a blind submission.

Exit status: 0 when clean, 1 when issues were found, 2 when a file is missing.
This is a source scan, not a compiler. Always build the PDF as well.
"""

from __future__ import annotations

import argparse
import re
import sys
from collections import Counter
from pathlib import Path


VENUE_PATTERNS = {
    "iclr": [r"\\usepackage(?:\[[^\]]*\])?\{iclr\d{4}_conference\}"],
    "icml": [r"\\usepackage(?:\[[^\]]*\])?\{icml\d{4}\}"],
    "neurips": [r"\\usepackage(?:\[[^\]]*\])?\{neurips_\d{4}\}"],
    "nature": [r"\\documentclass.*\{nature\}", r"\\documentclass.*\{sn-jnl\}"],
    "science": [r"\\documentclass.*\{science\}", r"\\documentclass.*\{scifile\}"],
}

# Options that de-anonymize a double-blind submission. They belong in the
# camera-ready phase only.
DEANONYMIZING_PATTERNS = {
    "iclr": {r"\\iclrfinalcopy\b": "\\iclrfinalcopy"},
    "icml": {r"\\usepackage\[[^\]]*\baccepted\b[^\]]*\]\{icml\d{4}\}": "the [accepted] style option"},
    "neurips": {
        r"\\usepackage\[[^\]]*\bfinal\b[^\]]*\]\{neurips_\d{4}\}": "the [final] style option",
        r"\\usepackage\[[^\]]*\bpreprint\b[^\]]*\]\{neurips_\d{4}\}": "the [preprint] style option",
    },
}
ACKNOWLEDGMENT_PATTERN = re.compile(r"\\(?:section|subsection|paragraph)\*?\{\s*Acknowledge?ments?\s*\}", re.IGNORECASE)

BAD_PATTERNS = {
    "placeholder text": r"\\todo\b|\b(?:TODO|FIXME|TBD|XXX|PLACEHOLDER)\b",
    "spacing hacks": r"\\vspace\*?\s*\{\s*-[^}]+\}|\\hspace\*?\s*\{\s*-[^}]+\}",
    "margin changes": (
        r"\\usepackage(?:\[[^\]]*\])?\{geometry\}"
        r"|\\(?:addtolength|setlength)\{\\(?:textwidth|textheight|oddsidemargin|evensidemargin|topmargin)\}"
    ),
    "tiny text": r"\\(?:scriptsize|tiny)\b",
    "manual bibliography environment": r"\\begin\{thebibliography\}",
}

COMMENT_PATTERN = re.compile(r"(?<!\\)%.*")
INCLUDE_PATTERN = re.compile(r"\\(?:input|include|subfile)\{([^}]+)\}")
LABEL_PATTERN = re.compile(r"\\label\{([^}]+)\}")
REF_PATTERN = re.compile(r"\\(?:ref|pageref|nameref|autoref|eqref|vref|[cC]ref|labelcref)\*?\{([^}]+)\}")
CITE_PATTERN = re.compile(r"\\[A-Za-z]*cite[A-Za-z]*\*?(?:\[[^\]]*\])*\{([^}]+)\}")
BIB_RESOURCE_PATTERN = re.compile(r"\\(?:bibliography|addbibresource)\{([^}]+)\}")
BIB_ENTRY_PATTERN = re.compile(r"@(\w+)\s*\{\s*([^,\s]+)")


def strip_comments(text: str) -> str:
    """Drop LaTeX comments so commented-out text never triggers a check."""
    return "\n".join(COMMENT_PATTERN.sub("", line) for line in text.splitlines())


def read_sources(paths: list[Path]) -> tuple[str, list[Path]]:
    """Return comment-free source of the given files plus everything they include."""
    seen: set[Path] = set()
    order: list[Path] = []
    chunks: list[str] = []

    def visit(path: Path) -> None:
        resolved = path.resolve()
        if resolved in seen:
            return
        if not path.exists():
            raise FileNotFoundError(path)
        seen.add(resolved)
        order.append(path)
        text = strip_comments(path.read_text(encoding="utf-8", errors="replace"))
        chunks.append(text)
        for target in INCLUDE_PATTERN.findall(text):
            child = path.parent / target.strip()
            if not child.suffix:
                child = child.with_suffix(".tex")
            # Generated or optional includes may be absent; only named inputs are required.
            if child.exists():
                visit(child)

    for path in paths:
        visit(path)
    return "\n".join(chunks), order


def split_keys(group: str) -> list[str]:
    return [key.strip() for key in group.split(",") if key.strip()]


def find_bib_files(text: str, sources: list[Path]) -> list[Path]:
    """Locate bibliography files named by \\bibliography or \\addbibresource."""
    found: list[Path] = []
    for group in BIB_RESOURCE_PATTERN.findall(text):
        for name in split_keys(group):
            for source in sources:
                candidate = source.parent / name
                if not candidate.suffix:
                    candidate = candidate.with_suffix(".bib")
                if candidate.exists() and candidate not in found:
                    found.append(candidate)
                    break
    return found


def find_bib_keys(paths: list[Path]) -> set[str]:
    keys: set[str] = set()
    for path in paths:
        if not path.exists():
            raise FileNotFoundError(path)
        for kind, key in BIB_ENTRY_PATTERN.findall(path.read_text(encoding="utf-8", errors="replace")):
            if kind.lower() not in {"comment", "preamble", "string"}:
                keys.add(key)
    return keys


def check(text: str, venue: str | None, phase: str, bib_keys: set[str] | None) -> list[str]:
    issues: list[str] = []

    if venue and not any(re.search(pattern, text) for pattern in VENUE_PATTERNS[venue]):
        issues.append(f"venue style not detected for {venue}; verify official template/style file")

    if venue and phase == "submission":
        for pattern, description in DEANONYMIZING_PATTERNS.get(venue, {}).items():
            if re.search(pattern, text):
                issues.append(f"anonymity: {description} de-anonymizes a {venue} submission")
        if venue in DEANONYMIZING_PATTERNS and ACKNOWLEDGMENT_PATTERN.search(text):
            issues.append("anonymity: acknowledgments section present in a blind submission")

    for name, pattern in BAD_PATTERNS.items():
        matches = re.findall(pattern, text)
        if matches:
            issues.append(f"{name}: {len(matches)} occurrence(s)")

    labels = LABEL_PATTERN.findall(text)
    for label, count in sorted(Counter(labels).items()):
        if count > 1:
            issues.append(f"duplicate label: {label}")

    label_set = set(labels)
    referenced = {key for group in REF_PATTERN.findall(text) for key in split_keys(group)}
    for ref in sorted(referenced - label_set):
        issues.append(f"unresolved local reference: {ref}")

    if bib_keys is not None:
        cited = {key for group in CITE_PATTERN.findall(text) for key in split_keys(group)}
        for key in sorted(cited - bib_keys - {"*"}):
            issues.append(f"citation key not found in bib files: {key}")

    return issues


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Preflight LaTeX manuscript sources.")
    parser.add_argument("tex", nargs="+", type=Path, help="Main .tex file; files it \\input or \\include are read automatically")
    parser.add_argument("--venue", choices=sorted(VENUE_PATTERNS), help="Target venue")
    parser.add_argument(
        "--phase",
        choices=["submission", "camera-ready"],
        default="submission",
        help="Submission phase; anonymity checks apply only to 'submission' (default)",
    )
    parser.add_argument(
        "--bib",
        action="append",
        type=Path,
        default=[],
        help="BibTeX file for citation checks; repeat for multiple files. "
        "Defaults to the files named by \\bibliography or \\addbibresource.",
    )
    args = parser.parse_args(argv)

    try:
        text, sources = read_sources(args.tex)
        bib_files = args.bib or find_bib_files(text, sources)
        bib_keys = find_bib_keys(bib_files) if bib_files else None
    except FileNotFoundError as exc:
        print(f"FAIL missing file: {exc}", file=sys.stderr)
        return 2

    issues = check(text, args.venue, args.phase, bib_keys)

    print(f"Checked {len(sources)} source file(s)" + (f" and {len(bib_files)} bib file(s)." if bib_files else "; no bib file found, citation keys not checked."))
    if issues:
        print("LaTeX preflight found issues:")
        for issue in issues:
            print(f"- {issue}")
        return 1

    print("LaTeX preflight passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
