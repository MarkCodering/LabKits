# Manuscript Craft

Use this reference when drafting or revising prose, section structure, figures, or claims.

## Claim Discipline

For each important claim, track:

```text
Claim:
Evidence:
Figure/table/theorem:
Scope:
Limitation:
Allowed wording:
Forbidden stronger wording:
```

Use conservative verbs when evidence is incomplete: `suggests`, `is consistent with`, `improves on`, `reduces`, `correlates with`. Use stronger verbs only when the design supports causality or proof.

## Abstract

Good abstracts answer:

1. What problem matters?
2. What was missing?
3. What did this paper do?
4. What evidence supports it?
5. What changes if the result is true?

For Nature/Science, favor broad context and concrete discovery. For ML conferences, favor contribution, method, and measured result.

## Introduction

Paragraph roles:

1. Field problem and why now.
2. Gap in current approaches.
3. Core idea or technical bet.
4. Contributions and evidence.
5. Reader map.

Avoid laundry-list contributions. Tie each contribution to a result, theorem, figure, or artifact.

## Related Work

Use related work to position the claim, not to recite papers.

Patterns:

- `X solves A but not B; our work targets B.`
- `Y is closest because...; it differs in...`
- `This line assumes...; we relax/test/change that assumption.`

## Methods

For algorithms/models:

- Inputs and outputs.
- Assumptions.
- Objective/loss.
- Architecture or procedure.
- Training/inference details.
- Complexity or compute where relevant.
- Failure modes.

For experimental science:

- Materials/data/cohort.
- Protocol.
- Controls.
- Statistical model.
- Exclusion criteria.
- Reproducibility details.

## Results

Each result subsection should have:

1. Question.
2. Experiment or analysis.
3. Main observation.
4. Interpretation.
5. Limitation or transition.

Do not open with table numbers. Open with the scientific question the table answers.

## Figures And Tables

Figure spine:

- Figure 1: problem/setup/core idea.
- Figure 2: main result.
- Figure 3: mechanism/ablation.
- Figure 4: robustness/generalization.
- Figure 5+: optional details, depending on venue.

Every figure caption should say what is plotted, what to notice, and why it matters. Avoid captions that only name axes.

## Limitations

Strong limitations sections are precise:

- What the method does not handle.
- Which experiments are missing.
- Where assumptions may fail.
- What users should not infer.
- What would change the conclusion.

Do not bury limitations in vague future work.

## LaTeX Hygiene

- Keep one canonical main file.
- Use semantic labels: `sec:`, `fig:`, `tab:`, `eq:`, `alg:`, `app:`.
- Avoid manual spacing hacks: negative `\vspace`, altered margins, tiny fonts.
- Prefer `\newcommand` for repeated notation, not one-off formatting.
- Keep bibliography keys stable and meaningful.
- Ensure all figures are source-controlled or intentionally generated.
