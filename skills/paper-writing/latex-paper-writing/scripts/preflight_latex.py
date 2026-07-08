#!/usr/bin/env python3
"""Lightweight LaTeX manuscript preflight checks for LabKits."""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path


VENUE_PATTERNS = {
    "iclr": [r"\\usepackage\{iclr\d{4}_conference\}", r"\\iclrfinalcopy"],
    "icml": [r"\\usepackage(?:\[[^\]]+\])?\{icml\d{4}\}"],
    "neurips": [r"\\usepackage(?:\[[^\]]+\])?\{neurips_\d{4}\}"],
    "nature": [r"\\documentclass.*\{nature\}", r"\\documentclass.*\{sn-jnl\}"],
    "science": [r"\\documentclass.*\{science\}", r"\\documentclass.*\{scifile\}"],
}

BAD_PATTERNS = {
    "placeholder text": r"\b(TODO|FIXME|TBD|XXX|PLACEHOLDER)\b",
    "spacing hacks": r"\\vspace\*?\s*\{-[^}]+\}|\\hspace\*?\s*\{-[^}]+\}",
    "margin changes": r"\\usepackage(?:\[[^\]]+\])?\{geometry\}|\\addtolength\{\\(?:textwidth|textheight|oddsidemargin|topmargin)\}",
    "tiny text": r"\\(?:scriptsize|tiny)\b",
    "manual bibliography environment": r"\\begin\{thebibliography\}",
}

LABEL_PATTERN = re.compile(r"\\label\{([^}]+)\}")
REF_PATTERN = re.compile(r"\\(?:ref|autoref|cref|Cref|eqref)\{([^}]+)\}")
CITE_PATTERN = re.compile(r"\\(?:cite|citet|citep|citealp|citeauthor|citeyear)(?:\[[^\]]*\])*\{([^}]+)\}")


def read_inputs(paths: list[Path]) -> str:
    chunks = []
    for path in paths:
        if not path.exists():
            raise FileNotFoundError(path)
        chunks.append(f"\n% FILE: {path}\n")
        chunks.append(path.read_text(encoding="utf-8", errors="replace"))
    return "\n".join(chunks)


def find_bib_keys(paths: list[Path]) -> set[str]:
    keys: set[str] = set()
    entry = re.compile(r"@\w+\s*\{\s*([^,\s]+)")
    for path in paths:
        if path.exists():
            keys.update(entry.findall(path.read_text(encoding="utf-8", errors="replace")))
    return keys


def main() -> int:
    parser = argparse.ArgumentParser(description="Preflight LaTeX manuscript sources.")
    parser.add_argument("tex", nargs="+", type=Path, help="Main .tex file plus optional included .tex files")
    parser.add_argument("--venue", choices=sorted(VENUE_PATTERNS), help="Target venue")
    parser.add_argument("--bib", action="append", type=Path, default=[], help="BibTeX file for citation checks; repeat for multiple files")
    args = parser.parse_args()

    try:
        text = read_inputs(args.tex)
    except FileNotFoundError as exc:
        print(f"FAIL missing file: {exc}", file=sys.stderr)
        return 2

    issues: list[str] = []

    if args.venue:
        patterns = VENUE_PATTERNS[args.venue]
        if not any(re.search(pattern, text) for pattern in patterns):
            issues.append(f"venue style not detected for {args.venue}; verify official template/style file")

    for name, pattern in BAD_PATTERNS.items():
        matches = re.findall(pattern, text, flags=re.IGNORECASE)
        if matches:
            issues.append(f"{name}: {len(matches)} occurrence(s)")

    labels = LABEL_PATTERN.findall(text)
    duplicate_labels = sorted({label for label in labels if labels.count(label) > 1})
    for label in duplicate_labels:
        issues.append(f"duplicate label: {label}")

    label_set = set(labels)
    for ref in sorted(set(REF_PATTERN.findall(text))):
        if ref not in label_set:
            issues.append(f"unresolved local reference: {ref}")

    if args.bib:
        bib_keys = find_bib_keys(args.bib)
        for cite_group in CITE_PATTERN.findall(text):
            for key in [part.strip() for part in cite_group.split(",")]:
                if key and key not in bib_keys:
                    issues.append(f"citation key not found in bib files: {key}")

    if issues:
        print("LaTeX preflight found issues:")
        for issue in issues:
            print(f"- {issue}")
        return 1

    print("LaTeX preflight passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
