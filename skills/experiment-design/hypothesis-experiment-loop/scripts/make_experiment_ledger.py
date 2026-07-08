#!/usr/bin/env python3
"""Generate a starter hypothesis-experiment ledger."""

from __future__ import annotations

import argparse
import json


def build_ledger(hypothesis: str, metric: str, target: str) -> dict:
    return {
        "hypothesis": hypothesis,
        "first_principles_rationale": "",
        "predictions": [
            {"name": "positive_prediction", "expected_observation": "", "falsifier": ""},
            {"name": "failure_mode_prediction", "expected_observation": "", "falsifier": ""},
            {"name": "alternative_discriminator", "expected_observation": "", "falsifier": ""},
        ],
        "alternative_hypotheses": [],
        "experiment_design": {
            "unit": "",
            "treatment": "",
            "control": "",
            "baseline": "",
            "variables": [],
            "confounders": [],
            "stopping_rule": "",
        },
        "metrics": {
            "primary": metric,
            "target": target,
            "guardrails": [],
        },
        "trials": [],
        "evidence_classification": "not_run",
        "broken_assumptions": [],
        "next_experiment": "",
        "current_conclusion": "",
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Create a JSON ledger for a hypothesis-driven experiment loop.")
    parser.add_argument("--hypothesis", required=True)
    parser.add_argument("--metric", default="primary_metric")
    parser.add_argument("--target", default="predefined_success_threshold")
    args = parser.parse_args()
    print(json.dumps(build_ledger(args.hypothesis, args.metric, args.target), indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
