# Contribute To LabKits

LabKits is meant to be a publishable, reusable research toolkit: practical enough for daily paper reading, clear enough for contributors to extend, and disciplined enough that agents do not become vague summarizers.

## Contribution Principles

- Build for researchers first. Every kit should improve reading, reviewing, experimenting, writing, or research decision-making.
- Prefer active cognition over passive summaries. A good kit makes the user predict, critique, compare, or synthesize.
- Keep claims testable. Separate what the agent knows, what it inferred, and what the source actually supports.
- Make kits portable. A kit should work as a native skill where possible and as plain harness instructions everywhere else.
- Keep the package source-readable. The `.skill` archive is a release artifact; the editable source should live beside it.

## Project Layout

```text
skills/
  agentic-simulation/
    agentic-solution-search.skill
    agentic-solution-search/
      SKILL.md
      references/
  experiment-design/
    hypothesis-experiment-loop.skill
    hypothesis-experiment-loop/
      SKILL.md
      references/
      scripts/
  paper-reading/
    cothinking.skill
    cothinking/
      SKILL.md
      references/
  paper-writing/
    latex-paper-writing.skill
    latex-paper-writing/
      SKILL.md
      references/
      scripts/
  math-understanding/
    math-knowledge-graph.skill
    math-knowledge-graph/
      SKILL.md
      references/
  ml-training/
    fine-tune-hyperparameter-search.skill
    fine-tune-hyperparameter-search/
      SKILL.md
      references/
      scripts/
agent-harness/
scripts/
env/
```

## Add Or Change A Skill

1. Edit or create a source directory under `skills/<category>/<skill-name>/`.
2. Put the main instructions in `SKILL.md`.
3. Put long reusable references in `references/` rather than crowding `SKILL.md`.
4. Rebuild the archive:

```bash
./scripts/package-skill.sh
```

5. Validate the repo:

```bash
./scripts/doctor.sh
```

## Pull Request Checklist

- The README still explains the user value clearly.
- The installer still works from a cloned checkout.
- `./scripts/doctor.sh` passes.
- Any changed `.skill` archive can be rebuilt from source.
- New instructions are specific enough for an agent to follow without guessing.
- The contribution does not include private papers, credentials, API keys, or unpublished user data.

## Style

- Use plain English.
- Keep agent instructions procedural and testable.
- Use examples only when they reduce ambiguity.
- Avoid generic productivity language; say what the researcher or agent actually does.

## Security And Privacy

Do not commit secrets, private corpora, unpublished papers, private reviewer comments, or logs from user sessions. When in doubt, include a small synthetic example instead.

## Maintainer

LabKits is maintained by Mark at Mindify AI.
