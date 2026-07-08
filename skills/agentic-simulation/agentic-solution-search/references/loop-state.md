# Loop State Format

Use this compact format for substantial agentic searches. Keep it short enough to update each iteration.

```text
Objective:
Success criteria:
Constraints:
Known facts:
Unknowns:

Frontier:
1. <candidate> - pursue | hold | prune - <reason>
2. <candidate> - pursue | hold | prune - <reason>

Current best path:
Evidence collected:
Pruned paths:
Next probe:
Stop condition:
```

## Update Rules

- Update `Known facts` only with observed evidence or user-provided facts.
- Move uncertainties into `Unknowns` until tested.
- Keep `Frontier` to 2-5 active candidates unless the task is explicitly exploratory.
- Use `Pruned paths` for decisions that should not be revisited without new evidence.
- Write `Next probe` as an action that can be executed or answered in one step.

## Evidence Types

Prefer evidence in this order:

1. Direct execution result: tests, logs, measurements, compiled artifact, reproduced error.
2. Source-backed fact: documentation, code inspection, primary source, dataset.
3. User-provided constraint or preference.
4. Reasoned inference explicitly marked as inference.
5. Analogy or precedent, used only as weak evidence.

## Stop Conditions

Use one of these:

- `Verified`: success criteria are met and checked.
- `Good enough`: remaining uncertainty is low-risk and disclosed.
- `Budget exhausted`: explain the best current path and untested risks.
- `Blocked`: name the exact blocker and the alternate attempts already made.
- `User decision needed`: present the smallest decision that unlocks progress.
