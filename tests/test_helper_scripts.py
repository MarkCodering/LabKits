"""Tests for the helper scripts bundled with LabKits skills.

Run from the repository root with:  python3 -m unittest discover -s tests -v
Standard library only, like the scripts themselves.
"""

from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import textwrap
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
PREFLIGHT = REPO_ROOT / "skills/paper-writing/latex-paper-writing/scripts/preflight_latex.py"
SWEEP_PLAN = REPO_ROOT / "skills/ml-training/fine-tune-hyperparameter-search/scripts/make_sweep_plan.py"
LEDGER = REPO_ROOT / "skills/experiment-design/hypothesis-experiment-loop/scripts/make_experiment_ledger.py"


def run(script: Path, *args: str) -> subprocess.CompletedProcess[str]:
    return subprocess.run([sys.executable, str(script), *args], capture_output=True, text=True, check=False)


class PreflightLatexTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.dir = Path(self._tmp.name)
        self.addCleanup(self._tmp.cleanup)

    def write(self, name: str, body: str) -> Path:
        path = self.dir / name
        path.write_text(textwrap.dedent(body), encoding="utf-8")
        return path

    def test_clean_manuscript_passes(self) -> None:
        self.write("refs.bib", "@article{chen2026, title={A}}\n@inproceedings{lee2025, title={B}}\n")
        self.write("method.tex", "\\section{Method}\\label{sec:method}\nSee \\citep{lee2025}.\n")
        main = self.write(
            "main.tex",
            r"""
            \documentclass{article}
            \usepackage{neurips_2026}
            \begin{document}
            \section{Intro}\label{sec:intro}
            As shown by \citet{chen2026}, and in \cref{sec:intro,sec:method}.
            \input{method}
            \bibliography{refs}
            \end{document}
            """,
        )
        result = run(PREFLIGHT, str(main), "--venue", "neurips")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("Checked 2 source file(s) and 1 bib file(s).", result.stdout)
        self.assertIn("LaTeX preflight passed.", result.stdout)

    def test_reports_each_kind_of_issue(self) -> None:
        self.write("refs.bib", "@article{known, title={A}}\n")
        main = self.write(
            "main.tex",
            r"""
            \documentclass{article}
            \usepackage[final]{neurips_2026}
            \usepackage[margin=1in]{geometry}
            \section{Intro}\label{sec:intro}
            \section{Again}\label{sec:intro}
            TODO write this. \vspace{-2mm} {\tiny small}
            See \ref{fig:missing} and \parencite{unknown, known}.
            \section*{Acknowledgments}
            \bibliography{refs}
            """,
        )
        result = run(PREFLIGHT, str(main), "--venue", "neurips")
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        for expected in (
            "anonymity: the [final] style option de-anonymizes a neurips submission",
            "anonymity: acknowledgments section present in a blind submission",
            "placeholder text: 1 occurrence(s)",
            "spacing hacks: 1 occurrence(s)",
            "margin changes: 1 occurrence(s)",
            "tiny text: 1 occurrence(s)",
            "duplicate label: sec:intro",
            "unresolved local reference: fig:missing",
            "citation key not found in bib files: unknown",
        ):
            self.assertIn(expected, result.stdout)
        self.assertNotIn("not found in bib files: known", result.stdout)

    def test_camera_ready_skips_anonymity_checks(self) -> None:
        main = self.write(
            "main.tex",
            "\\usepackage[final]{neurips_2026}\n\\section*{Acknowledgments}\nThanks.\n",
        )
        result = run(PREFLIGHT, str(main), "--venue", "neurips", "--phase", "camera-ready")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_comments_are_ignored(self) -> None:
        main = self.write(
            "main.tex",
            "Fine text. % TODO \\vspace{-1em} \\ref{nope}\nA 5\\% gain is not a comment: \\label{eq:gain}\n",
        )
        result = run(PREFLIGHT, str(main))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_comma_separated_references_are_split(self) -> None:
        main = self.write("main.tex", "\\label{a}\\label{b} \\cref{a, b} \\Cref{a,c}\n")
        result = run(PREFLIGHT, str(main))
        self.assertEqual(result.returncode, 1)
        self.assertIn("unresolved local reference: c", result.stdout)
        self.assertNotIn("reference: a", result.stdout)

    def test_missing_venue_style_is_reported(self) -> None:
        main = self.write("main.tex", "\\documentclass{article}\n")
        result = run(PREFLIGHT, str(main), "--venue", "icml")
        self.assertEqual(result.returncode, 1)
        self.assertIn("venue style not detected for icml", result.stdout)

    def test_missing_file_exits_2(self) -> None:
        result = run(PREFLIGHT, str(self.dir / "absent.tex"))
        self.assertEqual(result.returncode, 2)
        self.assertIn("FAIL missing file", result.stderr)


class SweepPlanTests(unittest.TestCase):
    def test_every_task_and_budget_produces_a_plan(self) -> None:
        expected_trials = {"small": 8, "medium": 24, "large": 64}
        for task in ("llm-lora", "llm-full", "vision", "classical"):
            for budget, max_trials in expected_trials.items():
                with self.subTest(task=task, budget=budget):
                    result = run(SWEEP_PLAN, "--task", task, "--budget", budget, "--metric", "accuracy", "--direction", "maximize")
                    self.assertEqual(result.returncode, 0, result.stderr)
                    plan = json.loads(result.stdout)
                    self.assertEqual(plan["metric"], {"name": "accuracy", "direction": "maximize"})
                    self.assertEqual(plan["budget"]["max_trials"], max_trials)
                    self.assertIn("learning_rate", plan["parameters"])
                    for spec in plan["parameters"].values():
                        if "min" in spec:
                            self.assertLess(spec["min"], spec["max"])

    def test_lora_plan_includes_adapter_knobs(self) -> None:
        plan = json.loads(run(SWEEP_PLAN, "--task", "llm-lora").stdout)
        self.assertTrue({"lora_rank", "lora_alpha", "lora_dropout"} <= set(plan["parameters"]))

    def test_unknown_task_is_rejected(self) -> None:
        self.assertNotEqual(run(SWEEP_PLAN, "--task", "nonsense").returncode, 0)


class ExperimentLedgerTests(unittest.TestCase):
    def test_ledger_has_required_structure(self) -> None:
        result = run(LEDGER, "--hypothesis", "X causes Y", "--metric", "accuracy", "--target", ">= 0.9")
        self.assertEqual(result.returncode, 0, result.stderr)
        ledger = json.loads(result.stdout)
        self.assertEqual(ledger["hypothesis"], "X causes Y")
        self.assertEqual(ledger["metrics"]["primary"], "accuracy")
        self.assertEqual(ledger["metrics"]["target"], ">= 0.9")
        self.assertEqual(ledger["evidence_classification"], "not_run")
        self.assertEqual(
            [p["name"] for p in ledger["predictions"]],
            ["positive_prediction", "failure_mode_prediction", "alternative_discriminator"],
        )

    def test_hypothesis_is_required(self) -> None:
        self.assertNotEqual(run(LEDGER).returncode, 0)


if __name__ == "__main__":
    unittest.main()
