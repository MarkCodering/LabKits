# Search Patterns

Choose a pattern based on uncertainty, cost, reversibility, and verification signal.

## Breadth-First Scan

Use when the problem is ambiguous or the first solution is likely to be parochial.

Pattern:

1. Generate 3-7 solution families.
2. Give each a central bet.
3. Identify the cheapest discriminating probe.
4. Run probes until one or two families dominate.

Best for: strategy, research directions, architecture options, product design, unclear bugs.

## Depth-First Probe

Use when one path is cheap, likely, and reversible.

Pattern:

1. State why this path is privileged.
2. Run the smallest probe.
3. Continue only if the probe strengthens the bet.
4. Backtrack quickly if the bet fails.

Best for: obvious code fixes, small repros, well-localized failures.

## Beam Search

Use when many candidates are plausible and evidence is partial.

Pattern:

1. Keep the best 2-4 candidates.
2. Score each after every probe.
3. Split candidates that are too broad.
4. Drop candidates that no longer have a plausible path to success.

Scoring dimensions: impact, likelihood, cost, reversibility, information gain, risk.

## Adversarial Review

Use when a bad answer is costly.

Pattern:

1. Build the best candidate.
2. Attack it from correctness, safety, edge-case, and user-fit angles.
3. Patch or replace it.
4. Verify the patched candidate against the original objective.

Best for: security, research claims, financial/legal/medical-adjacent reasoning, public docs.

## Experiment Loop

Use when the environment can provide feedback.

Pattern:

1. Form a hypothesis.
2. Define a measurable expected observation.
3. Run the smallest experiment.
4. Update the frontier based on observed results.

Best for: benchmarks, tests, UI prototypes, data analysis, performance tuning.

## Search Anti-Patterns

- Generating options with no discriminating probe.
- Picking the most familiar solution before mapping alternatives.
- Continuing a failing path because setup cost has already been paid.
- Treating user preference as empirical evidence.
- Treating no error as proof of correctness.
