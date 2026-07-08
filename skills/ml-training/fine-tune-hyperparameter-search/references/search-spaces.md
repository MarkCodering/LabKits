# Search Spaces

Use these as starting points, not universal truth. Narrow ranges when prior runs, model cards, or official recipes provide better constraints.

## Universal Fine-Tuning Parameters

| Parameter | Common range | Notes |
| --- | --- | --- |
| learning rate | log `1e-6` to `1e-2` | Most important. Range depends heavily on model family and whether all weights train. |
| batch size / effective batch | powers of 2 or hardware-limited | Track gradient accumulation separately. |
| epochs / max steps | task-dependent | Prefer early stopping or fixed budget for fair trials. |
| weight decay | log `1e-6` to `1e-1` plus `0` | Often interacts with optimizer and dataset size. |
| warmup ratio/steps | `0` to `0.1` | More important for transformers and large LR. |
| scheduler | constant, cosine, linear, one-cycle | Keep scheduler search small. |
| gradient clipping | `0.1` to `1.0` or off | Useful for unstable training. |
| seed | 2-5 values for finalists | Do not spend many seeds on early bad configs. |

## LLM Full Fine-Tuning

- learning rate: often lower than adapter tuning.
- sequence length: trade memory, context coverage, and packing.
- packing: important for short examples.
- precision: bf16/fp16/fp32 depends on hardware stability.
- gradient checkpointing: memory vs speed.
- optimizer: AdamW variants, 8-bit optimizers where appropriate.

## LLM LoRA / Adapter Tuning

High-impact knobs:

- `lora_rank`: 4, 8, 16, 32, 64.
- `lora_alpha`: often rank, 2x rank, or 4x rank.
- `lora_dropout`: 0.0 to 0.1.
- `target_modules`: attention only vs attention+MLP.
- learning rate: often higher than full fine-tuning.
- trainable modules: embeddings/head only when task requires vocabulary or labels.

Watch for:

- Overfitting small instruction sets.
- Catastrophic style drift.
- Eval set contamination.
- Sequence truncation hiding task failure.

## Vision Fine-Tuning

High-impact knobs:

- learning rate and layer-wise learning-rate decay.
- augmentation strength.
- input resolution.
- freeze/unfreeze schedule.
- weight decay.
- mixup/cutmix.
- label smoothing.

Watch for:

- Validation transforms accidentally differing from deployment transforms.
- Class imbalance.
- Too-small validation splits.

## Classical ML / Tree Models

High-impact knobs:

- model depth/leaves.
- learning rate.
- number of estimators.
- subsampling.
- feature subsampling.
- regularization.

Use cross-validation when data is small and leakage can be controlled.

## Bad Search Spaces

- Too many categorical choices at once.
- Wide architecture changes mixed with small optimizer tuning.
- Unbounded epochs without early stopping.
- Search spaces that include impossible batch sizes or memory-invalid configs.
- Post-hoc changes made after seeing test results.
