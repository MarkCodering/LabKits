# LabKits

Research operating kits for AI agents, built by Mark at Mindify AI.

LabKits is the researcher-facing sibling of ideas like gStack or gBrain: a portable stack of skills, prompts, harnesses, and environment conventions that help an AI agent work like a serious research partner instead of a generic chatbot. The first kit, **Cothinking**, turns paper reading into an active sparring session with prediction, visualization, section-by-section quizzes, and skeptical review checkpoints.

## Install

macOS, Linux, and WSL:

```bash
curl -fsSL https://raw.githubusercontent.com/mindify-ai/LabKits/main/scripts/install.sh | bash
```

Windows PowerShell:

```powershell
irm https://raw.githubusercontent.com/mindify-ai/LabKits/main/scripts/install.ps1 | iex
```

From a cloned checkout:

```bash
./scripts/install.sh
```

The installer creates `~/.labkits`, installs the packaged skill archive, installs the generic agent harness, and, when a Codex environment is present, expands the skill into `~/.codex/skills/cothinking`.

## What Is Included

- `skills/paper-reading/cothinking.skill` - packaged Cothinking skill archive.
- `skills/paper-reading/cothinking/` - editable source for the Cothinking skill.
- `agent-harness/LABKITS.md` - environment-independent harness instructions for agents that do not natively load `.skill` files.
- `scripts/install.sh` and `scripts/install.ps1` - one-command installers for Unix-like shells and Windows PowerShell.
- `scripts/doctor.sh` - local environment and package validation.
- `scripts/package-skill.sh` - rebuilds the `.skill` archive from source.
- `env/labkits.env.example` - optional environment variables for predictable installs.
- `CONTRIBUTE.md`, `SECURITY.md`, and `CHANGELOG.md` - OSS project guidance.

## Why LabKits

Most AI research help stops at summarization. LabKits pushes the agent into a more useful role:

- **Active reading**: the agent asks the researcher to predict, critique, and transfer ideas before revealing answers.
- **Visual compression**: concepts become Mermaid graphs, ASCII sketches, figure walkthroughs, or small study companions when useful.
- **Research taste**: the agent separates claims, hypotheses, evidence, and weak links.
- **Portable setup**: the same kit can be used inside Codex, other agent runtimes, or a plain prompt harness.

Think of it as a small research lab bench you can carry between machines and agent environments.

## Use

In Codex or any agent that can load installed skills, ask for Cothinking explicitly:

```text
Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/...
```

For agents without native skill loading, paste or attach `agent-harness/LABKITS.md` as system or project context, then provide the paper.

## OS And Agent Environment

| Environment | Status | Notes |
| --- | --- | --- |
| macOS | Supported | Uses `bash`, `curl`, and `unzip`; installs to `~/.labkits` and `~/.codex/skills` when available. |
| Linux | Supported | Same path and tool requirements as macOS. |
| WSL | Supported | Treated as Linux; recommended for Windows users who run Unix-style agents. |
| Windows PowerShell | Supported | Uses `Invoke-RestMethod` and `Expand-Archive`; installs to `$HOME\\.labkits`. |
| Codex | Supported | Skill source is expanded into the Codex skills directory. |
| Generic agents | Supported | Use `agent-harness/LABKITS.md` as the portable harness. |

Optional environment variables:

```bash
export LABKITS_HOME="$HOME/.labkits"
export CODEX_HOME="$HOME/.codex"
export LABKITS_REPO_RAW="https://raw.githubusercontent.com/mindify-ai/LabKits/main"
```

## Verify

```bash
./scripts/doctor.sh
```

The doctor checks OS support, required commands, archive integrity, source layout, and likely Codex install state.

## Develop

Edit the source skill in `skills/paper-reading/cothinking/`, then rebuild the package:

```bash
./scripts/package-skill.sh
./scripts/doctor.sh
```

The package command rewrites `skills/paper-reading/cothinking.skill` from the source directory.

## Roadmap

- More paper-reading kits for review writing, experiment reproduction, and related-work mapping.
- A benchmark harness for testing whether a kit improves researcher comprehension or decision quality.
- Runtime adapters for more agent environments.
- Versioned releases of individual kits.

## License

MIT License. Copyright (c) 2026 Mark Chen.
