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
      agents/
        openai.yaml
        claude.yaml
        gemini.yaml
  experiment-design/
    hypothesis-experiment-loop.skill
    hypothesis-experiment-loop/
      SKILL.md
      references/
      scripts/
      agents/
        openai.yaml
        claude.yaml
        gemini.yaml
  paper-reading/
    cothinking.skill
    cothinking/
      SKILL.md
      references/
      agents/
        openai.yaml
        claude.yaml
        gemini.yaml
  paper-writing/
    latex-paper-writing.skill
    latex-paper-writing/
      SKILL.md
      references/
      scripts/
      agents/
        openai.yaml
        claude.yaml
        gemini.yaml
  math-understanding/
    math-knowledge-graph.skill
    math-knowledge-graph/
      SKILL.md
      references/
      agents/
        openai.yaml
        claude.yaml
        gemini.yaml
  ml-training/
    fine-tune-hyperparameter-search.skill
    fine-tune-hyperparameter-search/
      SKILL.md
      references/
      scripts/
      agents/
        openai.yaml
        claude.yaml
        gemini.yaml
agent-harness/
scripts/
env/
```

Each skill's `agents/<harness>.yaml` is a small, harness-agnostic interface descriptor:

```yaml
interface:
  display_name: "Human-readable name"
  short_description: "One line for a picker UI"
  default_prompt: "A suggested invocation, phrased for that harness"
```

`SKILL.md` stays the single source of truth for what the skill does — `agents/*.yaml` only describes how a picker UI or install step should present it.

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

## Add A Harness

LabKits installs each skill natively into every harness it knows about, plus a generic fallback (`agent-harness/LABKITS.md`) for anything it doesn't. To add support for a new harness (e.g. Cursor, Windsurf):

1. Decide how that harness discovers skills/extensions: a directory it scans (like Codex's `~/.codex/skills`), or something that needs a generated manifest (like Gemini CLI's `gemini-extension.json`).
2. Add one row to the `harness_registry` array in `scripts/install.sh` (and the matching `$HarnessRegistry` in `scripts/install.ps1` and `scripts/doctor.sh`): the harness name, its home-directory env var, a default home directory, the subdirectory skills/extensions live in, and an adapter name.
3. If the harness just wants the skill directory copied as-is, reuse the existing `copy` adapter — no new code needed. If it needs a generated manifest or context file, add a new adapter function (see `install_gemini_adapter` in `scripts/install.sh` for the pattern: unzip to a temp dir, copy the contents, generate whatever native file the harness expects).
4. Add `agents/<harness>.yaml` to every skill under `skills/<category>/<skill-name>/agents/`, following the schema in "Project Layout" above.
5. Update the "OS And Agent Environment" table in `README.md` and the env var list in `env/labkits.env.example`.
6. Add the new harness's `<harness>.yaml` filename to `required_agent_interfaces` in `scripts/doctor.sh`, then run `./scripts/doctor.sh` — it validates that every skill has all required `agents/*.yaml` files and reports install state for every registered harness.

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
