# Contributing To LabKits

LabKits is meant to be a publishable, reusable research toolkit: practical enough for daily research work, clear enough for contributors to extend, and disciplined enough that agents do not become vague summarizers.

## Contribution Principles

- Build for researchers first. Every kit should improve reading, reviewing, experimenting, writing, or research decision-making.
- Prefer active cognition over passive summaries. A good kit makes the user predict, critique, compare, or synthesize.
- Keep claims testable. Separate what the agent knows, what it inferred, and what the source actually supports.
- Make kits portable. A kit is a standard [Agent Skills](https://agentskills.io) directory, so it works in any agent that loads `SKILL.md`, and as plain harness instructions everywhere else.
- Keep the package source-readable. The `.skill` archive is a release artifact; the editable source lives beside it.

## Project Layout

```text
skills/
  index.txt                      # generated: the archives the installers fetch
  <category>/
    <skill-name>.skill           # generated: zip of the source directory
    <skill-name>/
      SKILL.md                   # frontmatter + instructions; the source of truth
      references/                # long material loaded only when needed
      scripts/                   # optional helpers, Python standard library only
      agents/
        openai.yaml              # per-harness picker metadata
        claude.yaml
        gemini.yaml
.claude-plugin/marketplace.json  # Claude Code plugin listing every skill
agent-harness/LABKITS.md         # condensed instructions for agents without skill loading
scripts/                         # install.sh, install.ps1, doctor.sh, package-skill.sh
tests/                           # tests for the bundled helper scripts
env/labkits.env.example          # installer environment variables
```

`SKILL.md` starts with YAML frontmatter:

```yaml
---
name: skill-name            # must equal the directory name
description: What the skill does and exactly when an agent should use it (max 1024 chars).
license: MIT
metadata:
  author: Your Name
  version: "0.1.0"
---
```

The `description` is all an agent sees before deciding to load the skill, so spend effort there: say what it does and list the situations and phrasings that should trigger it.

Each `agents/<harness>.yaml` is a small interface descriptor:

```yaml
interface:
  display_name: "Human-readable name"
  short_description: "One line for a picker UI"
  default_prompt: "A suggested invocation, phrased for that harness"
```

`SKILL.md` stays the single source of truth for what the skill does. `agents/*.yaml` only describes how a picker UI should present it.

## Add Or Change A Skill

1. Edit or create a source directory under `skills/<category>/<skill-name>/`.
2. Put the main instructions in `SKILL.md`. Keep it under roughly 500 lines.
3. Put long reusable material in `references/` and point to it from `SKILL.md`, so it loads only when needed.
4. Refer to bundled files by paths relative to the skill directory (`scripts/tool.py`, `references/notes.md`). The skill is installed to a different location on every machine.
5. If the skill emits Mermaid, quote node labels. Unquoted parentheses and brackets are parse errors.
6. For a new skill, add its directory to the `skills` list in `.claude-plugin/marketplace.json` and add a section to `agent-harness/LABKITS.md`.
7. Bump `metadata.version` in the skill's frontmatter and add a line to `CHANGELOG.md`.
8. Rebuild the archives and the index, then validate:

```bash
./scripts/package-skill.sh
./scripts/doctor.sh
python3 -m unittest discover -s tests
```

`package-skill.sh` rewrites every `.skill` archive and `skills/index.txt`. The installers read that index, so a new skill needs no installer changes. `doctor.sh` fails if an archive or the index is out of date, if frontmatter is malformed, or if `SKILL.md` references a bundled file that does not exist.

## Helper Scripts

Skills may bundle small scripts under `scripts/`. Keep them dependency-free (Python standard library only), give them `--help`, print machine-readable output where it makes sense, and add tests under `tests/`.

## Add A Harness

LabKits installs each skill into every harness it knows about, plus a generic fallback (`agent-harness/LABKITS.md`) for anything it does not. Every supported harness loads a plain Agent Skills directory, so adding one is a registry row:

1. Find the directory the harness scans for skills (for example `~/.claude/skills` or `~/.gemini/skills`). Check its current documentation, since these locations change.
2. Add one row to `harness_registry` in `scripts/install.sh` and `scripts/doctor.sh`, and the matching entry in `$HarnessRegistry` in `scripts/install.ps1`: name, home-directory environment variable, default home, skills subdirectory, install-flag variable, and default flag (`auto` installs only when the harness home already exists).
3. Add `agents/<harness>.yaml` to every skill and add the filename to `required_agent_interfaces` in `scripts/doctor.sh`.
4. Update the compatibility table in `README.md`, the usage text in `scripts/install.sh`, and `env/labkits.env.example`.
5. Run the installer against a throwaway home to confirm the result, for example `HOME="$(mktemp -d)" LABKITS_INSTALL_<NAME>=1 ./scripts/install.sh`.

## Pull Request Checklist

- `./scripts/doctor.sh` passes and `python3 -m unittest discover -s tests` passes.
- Changed skills were repackaged with `./scripts/package-skill.sh` (archives and `skills/index.txt` are committed).
- The installer still works from a cloned checkout.
- New instructions are specific enough for an agent to follow without guessing.
- The README still explains the user value clearly.
- The contribution does not include private papers, credentials, API keys, or unpublished user data.

CI runs the same checks on every push and pull request, including a real install on Linux, macOS, and Windows.

## Style

- Use plain English.
- Keep agent instructions procedural and testable.
- Use examples only when they reduce ambiguity.
- Avoid generic productivity language; say what the researcher or agent actually does.

## Security And Privacy

Do not commit secrets, private corpora, unpublished papers, private reviewer comments, or logs from user sessions. When in doubt, include a small synthetic example instead. See [SECURITY.md](SECURITY.md) for reporting vulnerabilities.

## License

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).

## Maintainer

LabKits is maintained by Mark Chen at Mindify AI.
