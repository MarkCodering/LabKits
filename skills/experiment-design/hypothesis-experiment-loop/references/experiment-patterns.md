# Experiment Patterns

Use the simplest pattern that can distinguish the hypothesis from plausible alternatives.

## A/B Or Treatment-Control

Best for: product changes, interventions, model variants, biological/physical treatments.

Checklist:

- Randomization or credible assignment.
- Same measurement window.
- Baseline/control condition.
- Predefined primary metric.
- Guardrail metrics.
- Sample size or stopping rule.

Failure modes:

- Novelty effects.
- Selection bias.
- Metric gaming.
- Interference between units.
- Multiple-comparison fishing.

## Ablation Study

Best for: ML methods, mechanisms, pipelines, multi-component systems.

Checklist:

- Remove or replace one component at a time.
- Keep compute/data/training budget comparable.
- Include strongest baseline.
- Report negative ablations.

Interpretation:

- A component matters only if removing it changes the target metric beyond noise.
- A component may matter through interaction; use factorial designs if one-at-a-time ablations are misleading.

## Factorial Design

Best for: interactions between variables.

Pattern:

- Choose 2-4 factors.
- Pick 2-3 levels per factor.
- Run balanced combinations where feasible.
- Analyze main effects and interactions.

Use when tuning one factor at a time gives inconsistent results.

## Dose-Response / Scaling Curve

Best for: compute, data size, model size, concentration, exposure, training steps.

Checklist:

- Choose ordered levels.
- Measure monotonicity or threshold behavior.
- Include saturation/failure regions when safe.

Interpretation:

- Strong support comes from the curve shape matching the mechanism, not just one good endpoint.

## Counterfactual Or Negative Control

Best for: checking confounding and leakage.

Examples:

- Shuffle labels; performance should collapse.
- Use an irrelevant feature; effect should vanish.
- Test on a group where mechanism should not apply.
- Replace real signal with synthetic noise.

If a negative control succeeds, the experiment may be measuring leakage or bias.

## Validity Checks

- Internal validity: did the intervention cause the measured effect?
- External validity: where does the result generalize?
- Construct validity: does the metric measure the intended concept?
- Statistical conclusion validity: is the effect distinguishable from noise?
