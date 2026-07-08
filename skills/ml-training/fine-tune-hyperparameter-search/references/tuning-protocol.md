# Tuning Protocol

## Baseline First

Before sweeping:

1. Run or inspect a default/baseline config.
2. Verify training loss moves in the expected direction.
3. Verify validation metrics compute correctly.
4. Save the exact command and config.

If the baseline is broken, fix the pipeline before searching.

## Budget Tiers

Small budget:

- 3-8 trials.
- Manual or random search.
- Tune learning rate, effective batch size, and one regularization/adaptation knob.

Medium budget:

- 10-40 trials.
- Random, Bayesian, or ASHA.
- Add scheduler, warmup, weight decay, dropout/augmentation, LoRA rank/alpha.

Large budget:

- 50+ trials.
- Multi-fidelity search, ASHA/Hyperband, Bayesian optimization, population-based training if appropriate.
- Reserve budget for seed repeats and final retraining.

## Trial Lifecycle

1. Generate config.
2. Validate config against hardware and data constraints.
3. Train with fixed logging and checkpoint policy.
4. Evaluate on validation set.
5. Record metrics, runtime, memory, checkpoint, seed, and failure mode.
6. Prune, promote, or refine.

## Selection Rules

Pick the final config using:

- primary validation metric.
- guardrail metrics.
- variance across seeds for finalists.
- training stability.
- inference cost and memory.
- simplicity when scores are statistically tied.

Do not pick a config solely because it is the last run, the largest model, or the best single lucky seed.

## Leakage And Overfitting Checks

- Confirm no duplicate or near-duplicate examples cross splits.
- Keep test set untouched until final evaluation.
- Avoid prompt or preprocessing changes based on test failures.
- For time-series or user-level data, split by time/user/group as appropriate.
- Check if validation examples appear in pretraining/fine-tuning data when possible.

## Reporting Template

```text
Best config:
Validation result:
Test result, if used:
Baseline result:
Search budget:
Trials completed / failed / pruned:
Most sensitive parameters:
Guardrail metrics:
Reproduction command:
Residual risks:
```
