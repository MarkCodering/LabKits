# Graph Schema For Mathematical Reasoning

## Node Types

Use these prefixes for stable, composable IDs:

| Prefix | Type | Use |
| --- | --- | --- |
| `A` | Assumption | Given condition, regularity requirement, modeling assumption. |
| `D` | Definition | Symbol, object, operator, function, distribution, metric. |
| `E` | Equation | Displayed equation, objective, recurrence, estimator, constraint. |
| `T` | Transformation | Algebraic step, substitution, bound, relaxation, limit, optimization. |
| `C` | Claim | Theorem conclusion, lemma claim, paper claim, guarantee. |
| `M` | Model component | Architecture block, latent variable, layer, module, parameterization. |
| `R` | Result/evidence | Empirical result, ablation, figure/table support. |
| `Q` | Question/gap | Missing definition, unsupported jump, possible reviewer concern. |

## Edge Vocabulary

Prefer these labels. Add domain-specific labels only when they are clearer.

- `defines`
- `requires`
- `assumes`
- `instantiates`
- `substitutes into`
- `expands`
- `rearranges`
- `is equivalent under`
- `bounds`
- `relaxes`
- `approximates`
- `marginalizes`
- `conditions on`
- `optimizes`
- `takes gradient of`
- `takes expectation over`
- `takes limit`
- `implies`
- `contradicts`
- `is evidence for`
- `is consistent with`
- `fails when`

## Edge Warrant Format

For non-obvious edges, include a warrant table:

| Edge | Warrant | Confidence |
| --- | --- | --- |
| `A1 -> C1` | "Uses compactness assumption to guarantee maximizer exists." | high |
| `E1 -> T1` | "Completing the square; algebra not independently verified." | medium |
| `R1 -> C1` | "Benchmark result supports but does not prove general claim." | low |

Confidence means confidence in the edge interpretation, not confidence that the paper is correct.

## Mermaid Pattern

```mermaid
graph TD
  A1["Assumption: x is sampled i.i.d."] -->|requires| E1["Estimator definition"]
  D1["Definition: loss L(theta)"] -->|defines| E2["Objective: minimize E[L(theta)]"]
  E1 -->|substitutes into| T1["Empirical risk approximation"]
  T1 -->|optimizes| C1["Claim: learned parameter theta_hat"]
  A1 -->|fails when| Q1["Gap: distribution shift"]
```

### Mermaid Syntax Rules

Math breaks unquoted Mermaid labels, and a graph that does not render explains nothing.

- Wrap every node label in double quotes: `E1["loss L(theta)"]`. Unquoted `(`, `)`, `[`, `]`, `{`, `}`, `|`, and `;` are parse errors.
- Keep node IDs plain (`A1`, `E2`, `T3`); put all math in the quoted label.
- Inside a label, write a literal double quote as `#quot;`.
- Use plain-text math in labels (`sum_i x_i`, `E[L(theta)]`, `theta_hat`). Put typeset LaTeX in the notation ledger or the explanation, not in the graph.
- Keep edge labels to short verb phrases without parentheses or pipes.

## Decomposition Heuristics

- Split by quantifiers first, then by equations, then by proof moves.
- Treat "there exists", "for all", "assuming", "where", "such that", and "therefore" as graph boundary markers.
- Convert long equations into term nodes only when each term has a distinct role.
- Use subgraphs for repeated mechanisms: recurrence, iterative optimization, variational bound, attention block, sampling loop.
- Keep empirical evidence separate from mathematical implication. Experiments rarely prove theorem-like claims.

## Consistency Checks

- Are domains and codomains compatible?
- Do matrix/tensor shapes align?
- Are random variables conditioned on the right sigma-field/context?
- Are expectations, gradients, and limits interchangeable only under stated conditions?
- Does the conclusion depend on an assumption omitted from the displayed equation?
- Does any edge reverse causality or proof dependency?
