# Visual Patterns for Paper Sparring

Detailed guidance for each visualization medium. Selection rule lives in SKILL.md Step 4; this file covers *how* to execute each one well.

## Mermaid flowchart — method pipelines

Best for: training loops, multi-stage methods, data flow through an architecture.

Pattern:
- Left-to-right (`graph LR`) for pipelines, top-down (`graph TD`) for hierarchies.
- Max ~10 nodes. If the method needs more, you're transcribing, not compressing — cut to the novel path and gray-box the standard parts.
- Mark the paper's novel contribution visually: label the novel node(s) explicitly, e.g. `NEW: verifier loop`.
- Annotate edges with what flows (gradients, tokens, rewards), not just arrows.
- Quote any node label that contains parentheses, brackets, braces, or pipes: `B["Sample k paths (temperature 0.7)"]`. Unquoted, those characters are Mermaid parse errors and the diagram will not render.

Example skeleton:

```mermaid
graph LR
    A[Prompt] --> B[Base LM sample k paths]
    B --> C[NEW: Verbal critic scores each step]
    C --> D[Weighted aggregation]
    D --> E[Final answer]
    C -.->|natural-language feedback| B
```

## Knowledge graph — paper decomposition (Step 3)

Best for: the mandatory whole-paper map built after the first-principles probe.

- Use `graph TD` with **every edge labeled** by a verb phrase: `-->|assumes|`, `-->|is evidence for|`, `-->|fails when|`. An unlabeled edge is a bug — the verbal relation IS the content.
- Style the fundamental-hypothesis node distinctly so the eye finds the root of the argument.
- Edge label vocabulary (extend as needed): assumes, enables, builds on, is measured by, is evidence for, is consistent with, contradicts, fails when, trades off against, generalizes.
- Epistemically grade evidence edges honestly: `is evidence for` (experiment discriminates) vs `is consistent with` (experiment compatible but not discriminating). Downgrading an edge mid-session is a feature — announce it.

Example skeleton:

```mermaid
graph TD
    H[HYPOTHESIS: step errors are locally detectable]:::hyp
    M[Verbal critic module] -->|assumes| H
    M -->|enables| A[Step-level revision]
    A -->|is measured by| T3[Table 3: +12% GSM8K]
    T3 -->|is evidence for| H
    AB[Ablation: no critic] -->|is consistent with| H
    L[Limitation: long chains] -->|fails when| A
    classDef hyp stroke-width:3px
```

## Mermaid mindmap / graph — positioning & concepts

Best for: "where does this paper sit in the field", related-work maps, taxonomy sections.

- Center = the paper's core idea. Branches = the 3–4 lines of prior work it builds on or contrasts with.
- One node per branch stating the *delta*: what this paper does differently, not just the citation cluster name.

## ASCII sketch — fast inline structure

Best for: mid-discussion clarification, quiz hints, anything where artifact overhead would break conversational flow.

- Keep under ~12 lines. Boxes and arrows with `[ ]`, `-->`, `|`.
- Great for showing a 2x2 (e.g., method comparison axes) or a simple before/after.

```
   Standard CoT              This paper
[reason] -> [answer]    [reason] -> [verify each step]
                                        |
                              [revise] <-+ (if flagged)
```

## Figures-first walkthrough — plot-driven papers

Best for: papers whose argument lives in the figures (most empirical ML papers, vision papers, scaling-law papers).

Procedure:
1. Identify the 3–5 load-bearing figures (usually: main results table/plot, one ablation, one qualitative example).
2. For each: state what axes/columns mean in one line, then quiz BEFORE interpreting: "What would this plot look like if the paper's claim were false?"
3. Then interpret, flagging anything suspicious (truncated axes, missing baselines, cherry-picked seeds, no error bars).

For uploaded PDFs, rasterize the figure pages so you're reading the actual plots, not guessing from captions.

## Results reconstruction — tables and numbers

Best for: results sections where the key comparison is buried in a large table.

- Rebuild only the decisive comparison as a minimal table: the paper's method vs. the strongest baseline on the 2–3 metrics that matter. Drop everything else.
- Always compute and show the delta (absolute and relative) — papers often report raw numbers and let readers miss that the gain is 0.4%.
- Note what's *missing*: which baseline you'd expect but don't see.

## Interactive HTML companion — on request or for revisit-later

Best for: user explicitly wants a study artifact, is preparing for a discussion/journal club, or wants to quiz themselves later.

Build ONE self-contained HTML artifact (no external calls, no localStorage — state in JS variables) containing:
- Collapsible sections mirroring the paper structure, each with the visual + compressed explanation
- Quiz cards with hidden answers (click to reveal), reusing the session's quiz questions
- A "3-layer summary" panel at top (sentence / paragraph / key figure logic)

If the environment has a frontend or design skill, follow it for styling. Keep it dense and readable — this is a study tool, not a landing page.

## Anti-patterns (all media)

- A diagram that requires the prose to understand it (then it compresses nothing)
- Decorative visuals for sections with no structure (intro, related work usually need none)
- More than one visual per section
- Reproducing the paper's own figure as a description when you could just direct attention to it and quiz on it
