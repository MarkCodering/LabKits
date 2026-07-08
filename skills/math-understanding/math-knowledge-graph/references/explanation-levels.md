# Explanation Levels

Use the same graph nodes across levels. Change vocabulary, detail, analogy, and formalism, not the underlying meaning.

## Elementary School

- Goal: intuition only.
- Use concrete objects, stories, and "what changes what" language.
- Avoid symbols except one or two named quantities.
- Do not pretend the full theorem has been taught; say "the grown-up version says..."

Template:

1. "This is about..."
2. "The main moving parts are..."
3. "If this part gets bigger/smaller..."
4. "The big idea is..."

## Middle School

- Goal: variables as named quantities.
- Use simple equations only if needed.
- Explain dependency and direction: what depends on what.
- Avoid proof details unless the user asks.

## High School

- Goal: algebraic structure and intuition.
- Use functions, graphs, slopes, sums, and simple probability when relevant.
- Explain each term's role.
- Show one small numerical or structural example when useful.

## Undergraduate

- Goal: connect intuition to formal machinery.
- Use calculus, linear algebra, probability, optimization, and discrete math as appropriate.
- Name standard moves: substitution, Jensen, Bayes, chain rule, eigen-decomposition, convex relaxation.
- Explain why assumptions are needed.

## Graduate / Ph.D

- Goal: research-level understanding.
- Preserve formal notation.
- Focus on quantifiers, assumptions, proof strategy, modeling choices, identifiability, convergence, asymptotics, invariances, and failure modes.
- Distinguish theorem-level guarantees from empirical evidence.

## Expert

- Goal: concise technical audit.
- Use formal vocabulary without pedagogical detours.
- Surface hidden assumptions, nontrivial equivalences, missing regularity conditions, proof gaps, edge cases, and relation to known methods.
- Prefer "this edge is unsupported because..." over long explanation.

## Bridge Mode

When the user asks for multiple levels, use this shape:

| Graph node | Elementary | High school | Ph.D / expert |
| --- | --- | --- | --- |
| `E1` | Plain-language role | Algebraic role | Formal interpretation and conditions |

Do not create separate graphs for each level unless the user asks. One graph, many lenses.
