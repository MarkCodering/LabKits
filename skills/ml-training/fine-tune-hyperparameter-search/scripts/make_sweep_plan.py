#!/usr/bin/env python3
"""Generate starter hyperparameter-search plans for fine-tuning."""

from __future__ import annotations

import argparse
import json
from copy import deepcopy


BASE = {
    "metric": {"name": "eval_loss", "direction": "minimize"},
    "budget": {"tier": "small", "max_trials": 8, "seed_repeats_for_finalists": 2},
    "scheduler": {"type": "random", "early_stopping": "manual_after_first_signal"},
    "guardrails": ["train_loss_decreases", "no_validation_leakage", "memory_fits", "checkpoint_reproducible"],
    "parameters": {},
}


TASK_SPACES = {
    "llm-lora": {
        "learning_rate": {"type": "log_float", "min": 1e-5, "max": 5e-4},
        "effective_batch_size": {"type": "categorical", "values": [16, 32, 64, 128]},
        "warmup_ratio": {"type": "float", "min": 0.0, "max": 0.1},
        "weight_decay": {"type": "categorical", "values": [0.0, 0.001, 0.01]},
        "lora_rank": {"type": "categorical", "values": [8, 16, 32]},
        "lora_alpha": {"type": "categorical", "values": [16, 32, 64]},
        "lora_dropout": {"type": "float", "min": 0.0, "max": 0.1},
        "max_seq_length": {"type": "categorical", "values": [1024, 2048, 4096]},
    },
    "llm-full": {
        "learning_rate": {"type": "log_float", "min": 5e-7, "max": 5e-5},
        "effective_batch_size": {"type": "categorical", "values": [16, 32, 64]},
        "warmup_ratio": {"type": "float", "min": 0.0, "max": 0.08},
        "weight_decay": {"type": "log_float_or_zero", "min": 1e-6, "max": 0.05, "include_zero": True},
        "max_grad_norm": {"type": "categorical", "values": [0.3, 0.5, 1.0]},
    },
    "vision": {
        "learning_rate": {"type": "log_float", "min": 1e-5, "max": 1e-2},
        "batch_size": {"type": "categorical", "values": [16, 32, 64, 128]},
        "weight_decay": {"type": "log_float_or_zero", "min": 1e-6, "max": 0.1, "include_zero": True},
        "augmentation_strength": {"type": "categorical", "values": ["low", "medium", "high"]},
        "dropout": {"type": "float", "min": 0.0, "max": 0.5},
        "layer_decay": {"type": "float", "min": 0.65, "max": 1.0},
    },
    "classical": {
        "learning_rate": {"type": "log_float", "min": 0.005, "max": 0.3},
        "max_depth": {"type": "int", "min": 2, "max": 12},
        "n_estimators": {"type": "int", "min": 100, "max": 2000},
        "subsample": {"type": "float", "min": 0.5, "max": 1.0},
        "colsample": {"type": "float", "min": 0.5, "max": 1.0},
        "regularization": {"type": "log_float_or_zero", "min": 1e-8, "max": 10.0, "include_zero": True},
    },
}

MAX_TRIALS = {"small": 8, "medium": 24, "large": 64}
SCHEDULER = {"small": "random", "medium": "bayesian_or_asha", "large": "asha_or_hyperband"}


def build_plan(task: str, budget: str, metric: str, direction: str) -> dict:
    plan = deepcopy(BASE)
    plan["metric"] = {"name": metric, "direction": direction}
    plan["budget"]["tier"] = budget
    plan["budget"]["max_trials"] = MAX_TRIALS[budget]
    plan["scheduler"]["type"] = SCHEDULER[budget]
    plan["parameters"] = deepcopy(TASK_SPACES[task])
    plan["notes"] = [
        "Run a baseline before launching the sweep.",
        "Keep the test set untouched until final evaluation.",
        "Repeat finalist configs with additional seeds before declaring a winner.",
    ]
    return plan


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate a starter fine-tuning hyperparameter search plan.")
    parser.add_argument("--task", choices=sorted(TASK_SPACES), required=True)
    parser.add_argument("--budget", choices=sorted(MAX_TRIALS), default="small")
    parser.add_argument("--metric", default="eval_loss")
    parser.add_argument("--direction", choices=["minimize", "maximize"], default="minimize")
    args = parser.parse_args()

    print(json.dumps(build_plan(args.task, args.budget, args.metric, args.direction), indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
