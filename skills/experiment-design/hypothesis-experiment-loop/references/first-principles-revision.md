# First-Principles Hypothesis Revision

Use this when results contradict the current hypothesis or repeated optimization fails.

## Build The Causal Skeleton

Represent the hypothesis as:

```text
Assumptions -> Mechanism -> Predictions -> Measurements
```

Then ask:

- Which assumption is necessary?
- Which mechanism step creates the predicted effect?
- Which measurement is supposed to reveal it?
- What else could create the same measurement?

## Broken-Assumption Patterns

- **Wrong mechanism**: the causal process does not operate as assumed.
- **Wrong scope**: the mechanism works only under narrower conditions.
- **Wrong measurement**: the metric does not capture the target property.
- **Wrong baseline**: the comparison condition is too weak, too strong, or not comparable.
- **Hidden confounder**: another variable explains the observation.
- **Optimization artifact**: tuning improved the metric without improving the underlying property.
- **Insufficient power**: the experiment cannot detect the expected effect.

## Revision Template

```text
Original hypothesis:
Contradicting observation:
Failed prediction:
Broken assumption:
Revised hypothesis:
Why this revision is simpler/better:
New discriminating prediction:
Next experiment:
```

## Revision Standards

A good revised hypothesis:

- Explains the original rationale.
- Explains the new contradictory evidence.
- Makes a new falsifiable prediction.
- Requires fewer ad hoc patches than alternatives.
- Narrows scope when appropriate instead of overgeneralizing.

## When Not To Revise

Do not revise the hypothesis yet when:

- The experiment was invalid.
- The measurement pipeline is broken.
- The result is within expected noise.
- The effect depends on an uncontrolled confounder.
- The observed contradiction came from a post-hoc subgroup.

Fix the experiment first.
