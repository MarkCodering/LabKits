<div align="center">

<img src="./logo.png" alt="LabKits: research operating kits for AI agents" width="320">

# LabKits

**Research skills that make an AI agent work like a lab partner, not a summarizer.**

[![CI](https://github.com/MarkCodering/LabKits/actions/workflows/ci.yml/badge.svg)](https://github.com/MarkCodering/LabKits/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Format: Agent Skills](https://img.shields.io/badge/format-Agent%20Skills-6c5ce7.svg)](https://agentskills.io)
[![Works with Claude Code, Codex, Gemini CLI](https://img.shields.io/badge/works%20with-Claude%20Code%20%C2%B7%20Codex%20%C2%B7%20Gemini%20CLI-14b8a6.svg)](#compatibility)

[The kits](#the-kits) · [Install](#install) · [Use](#use) · [How it works](#how-it-works) · [Compatibility](#compatibility) · [Contributing](#contributing)

</div>

---

Ask a general-purpose agent about a paper and you get a summary. It is fluent, it is passive, and it is gone from your head in an hour. Ask it to run an experiment and it will happily tune toward the number you hoped for.

LabKits is a set of six open-source [Agent Skills](https://agentskills.io) that give the agent a research method instead. Each kit is a procedure with guardrails: the agent quizzes you before revealing a result, labels every step of a derivation with its justification, keeps a ledger of what was actually observed, and refuses to call something verified without an observable check. It is in the spirit of gStack and gBrain, built for researchers, by Mark Chen at Mindify AI.

One install covers Claude Code, Codex, and Gemini CLI. Everything else can use a single Markdown harness file.

## The kits

| Kit | Reach for it when | What the agent does differently |
| --- | --- | --- |
| [**Cothinking**](skills/paper-reading/cothinking/SKILL.md) | You need to actually understand a paper, not skim a summary | Triage card, counterfactual test of the paper's core hypothesis, a labeled knowledge graph, then section-by-section sparring: it explains, quizzes, and waits for your answer |
| [**Math Knowledge Graph**](skills/math-understanding/math-knowledge-graph/SKILL.md) | A theorem, loss, or derivation is too dense to hold in your head | Notation ledger, atomic nodes, and a reasoning graph where every edge carries a verb and a warrant, explained at any level from elementary school to expert |
| [**Agentic Solution Search**](skills/agentic-simulation/agentic-solution-search/SKILL.md) | A problem has several plausible approaches and the first idea is tempting | Maps solution families, keeps a small ranked frontier, runs the cheapest discriminating probe, prunes on evidence, and states its stop condition |
| [**Hypothesis Experiment Loop**](skills/experiment-design/hypothesis-experiment-loop/SKILL.md) | You are designing experiments or a result contradicts what you expected | Makes the hypothesis falsifiable, derives predictions first, separates raw observations from interpretation, and revises the hypothesis from first principles instead of forcing the result |
| [**Fine-Tune Hyperparameter Search**](skills/ml-training/fine-tune-hyperparameter-search/SKILL.md) | You are about to spend GPU hours on a sweep | Audits splits and the baseline before tuning, sizes the search to the budget, logs every trial, and repeats finalists across seeds before declaring a winner |
| [**LaTeX Paper Writing**](skills/paper-writing/latex-paper-writing/SKILL.md) | You are drafting, converting, or preflighting a manuscript for NeurIPS, ICML, ICLR, Nature, or Science | Checks the venue's current author kit first, keeps an evidence ledger so no claim outruns its results, and preflights the source for hacks and anonymity slips |

Together they cover one pass through a research project:

```mermaid
flowchart LR
    R["<b>Read</b><br/>Cothinking"] --> M["<b>Formalize</b><br/>Math Knowledge Graph"]
    M --> S["<b>Explore</b><br/>Solution Search"]
    S --> H["<b>Test</b><br/>Experiment Loop"]
    H --> T["<b>Tune</b><br/>Hyperparameter Search"]
    T --> W["<b>Write</b><br/>LaTeX Paper Writing"]
    H -. "hypothesis contradicted" .-> S
```

Each kit stands alone. Install all six or only the ones you need.

## Install

### Claude Code plugin

Inside Claude Code:

```text
/plugin marketplace add MarkCodering/LabKits
/plugin install labkits@labkits
```

The kits load as `/labkits:cothinking`, `/labkits:math-knowledge-graph`, and so on, and update through the plugin manager.

### Installer script

Installs the kits for every supported agent it finds on your machine (Claude Code, Codex, Gemini CLI).

macOS, Linux, and WSL:

```bash
curl -fsSL https://raw.githubusercontent.com/MarkCodering/LabKits/main/scripts/install.sh | bash
```

Windows PowerShell:

```powershell
irm https://raw.githubusercontent.com/MarkCodering/LabKits/main/scripts/install.ps1 | iex
```

From a clone:

```bash
git clone https://github.com/MarkCodering/LabKits.git
cd LabKits
./scripts/install.sh
```

Start a new agent session afterwards so it picks up the new skills.

> [!NOTE]
> For Claude Code, use either the plugin or the installer, not both, or each kit will show up twice. To run the installer for your other agents only, set `LABKITS_INSTALL_CLAUDE=0`.

### Other ways

- **`skills` CLI:** `npx skills add MarkCodering/LabKits` discovers all six kits and installs the ones you pick into the agents you choose.
- **By hand:** copy any `skills/<category>/<kit>/` directory into your agent's skills folder. A kit is just a folder with a `SKILL.md`.
- **Any other agent:** paste or attach [`agent-harness/LABKITS.md`](agent-harness/LABKITS.md) as system or project context.

### Installer options

| Goal | macOS, Linux, WSL | Windows PowerShell |
| --- | --- | --- |
| List the kits | `./scripts/install.sh --list` | `.\scripts\install.ps1 -List` |
| Install only some | `./scripts/install.sh --only cothinking,latex-paper-writing` | `.\scripts\install.ps1 -Only cothinking,latex-paper-writing` |
| Uninstall | `./scripts/install.sh --uninstall` | `.\scripts\install.ps1 -Uninstall` |

Through the one-line pipe, pass options after `bash -s --`:

```bash
curl -fsSL https://raw.githubusercontent.com/MarkCodering/LabKits/main/scripts/install.sh | bash -s -- --only cothinking
```

In PowerShell, set `$env:LABKITS_SKILLS = "cothinking"` or `$env:LABKITS_UNINSTALL = "1"` before running the one-liner.

Uninstall removes only folders that carry the installer's `.labkits` marker, so it never deletes a skill you created yourself.

<details>
<summary><b>Where files go, and how to change it</b></summary>

| Target | Default location | Installed when | Controls |
| --- | --- | --- | --- |
| Claude Code | `~/.claude/skills/<kit>/` | `~/.claude` exists | `LABKITS_INSTALL_CLAUDE`, `CLAUDE_HOME` |
| Codex | `~/.codex/skills/<kit>/` | `~/.codex` exists | `LABKITS_INSTALL_CODEX`, `CODEX_HOME` |
| Gemini CLI | `~/.gemini/skills/<kit>/` | `~/.gemini` exists | `LABKITS_INSTALL_GEMINI`, `GEMINI_HOME` |
| Shared skills directory | `~/.agents/skills/<kit>/` | only when asked | `LABKITS_INSTALL_AGENTS`, `LABKITS_AGENTS_HOME` |
| Archives and generic harness | `~/.labkits/` | always | `LABKITS_HOME` |

Each `LABKITS_INSTALL_*` flag takes `1` (always install), `0` (never), or `auto` (install when that agent's home directory exists, the default for the first three). For example, to install for Codex on a machine where it has not run yet:

```bash
LABKITS_INSTALL_CODEX=1 ./scripts/install.sh
```

Codex and Gemini CLI also read `~/.agents/skills`. If you prefer that single shared copy, set `LABKITS_INSTALL_AGENTS=1` together with `LABKITS_INSTALL_CODEX=0` and `LABKITS_INSTALL_GEMINI=0` so nothing is listed twice.

See [`env/labkits.env.example`](env/labkits.env.example) for every variable.

</details>

## Use

Ask for a kit by name, or just describe the task. Each kit's description tells the agent when to load it.

```text
Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/...
```

```text
Use LabKits Math Knowledge Graph to explain this loss function at undergraduate and expert levels.
```

```text
Use LabKits Agentic Solution Search to explore approaches before we commit to an implementation.
```

```text
Use LabKits Hypothesis Experiment Loop to design experiments for this hypothesis, and revise it if the results contradict it.
```

```text
Use LabKits Fine-Tune Hyperparameter Search to design a LoRA sweep for this dataset on one 24 GB GPU.
```

```text
Use LabKits LaTeX Paper Writing to turn these results into an ICML-ready draft.
```

To invoke a kit explicitly:

| Agent | Explicit invocation |
| --- | --- |
| Claude Code (plugin) | `/labkits:cothinking` |
| Claude Code (installer) | `/cothinking` |
| Codex | `$cothinking` |
| Gemini CLI | Name the skill in your prompt and approve the activation prompt; `gemini skills list` shows what is installed |

### What a session feels like

A shortened, illustrative Cothinking exchange:

```text
You    Use LabKits Cothinking on this paper: https://arxiv.org/abs/...

Agent  What's your goal: (a) decide in 5 minutes if it deserves a deep read,
       (b) understand the method well enough to review it, or
       (c) extract something specific?

You    (b)

Agent  Before I give you my read: from the title and abstract alone, what do
       you think the paper claims to show?

You    That adding a verifier improves multi-step reasoning accuracy.

Agent  Close. That is the headline claim. The bet underneath it is narrower:
       that reasoning errors are detectable from a single step's text.
       Play the world where that is false. What is the first result in this
       paper that stops making sense?
```

The agent explains, asks, and stops. You do the thinking that makes the paper stick.

## How it works

A kit is a standard Agent Skills directory:

```text
skills/paper-writing/latex-paper-writing/
├── SKILL.md           # name, description, and the procedure the agent follows
├── references/        # longer material, read only when the procedure calls for it
├── scripts/           # optional helper, Python standard library only
└── agents/            # per-agent picker metadata (display name, default prompt)
```

- **Loaded on demand.** Agents keep only each kit's name and description in context and read the full instructions when a task matches. Claude Code estimates the six descriptions at about 1,200 tokens combined, and each kit at 1,500 to 3,500 tokens when it fires (`claude plugin details labkits`).
- **Procedures, not personas.** Every kit has an ordered workflow, a ledger or state format to keep, and explicit guardrails such as "do not tune on the test set" and "a bare arrow is a bug".
- **Honest about evidence.** The kits make the agent separate what a source says, what it inferred, and what it verified, and say when a pass is abstract-only or a venue rule was not checked.
- **Portable.** The same folder works in any agent that implements Agent Skills. `agent-harness/LABKITS.md` condenses all six for agents that do not.

### Bundled helper scripts

Three kits ship a small script the agent can run. They need only Python 3 and its standard library.

| Script | Kit | What it does |
| --- | --- | --- |
| `preflight_latex.py` | LaTeX Paper Writing | Scans `.tex` sources (following `\input`) for placeholders, spacing and margin hacks, duplicate or unresolved labels, missing citation keys, and anonymity slips in a blind submission |
| `make_sweep_plan.py` | Fine-Tune Hyperparameter Search | Emits a starter JSON search plan for LoRA, full fine-tuning, vision, or classical models at a small, medium, or large budget |
| `make_experiment_ledger.py` | Hypothesis Experiment Loop | Emits a JSON ledger with slots for predictions, falsifiers, design, trials, and the evidence classification |

```bash
python3 skills/paper-writing/latex-paper-writing/scripts/preflight_latex.py paper/main.tex --venue neurips
```

## Compatibility

| Environment | Status | How the kits load |
| --- | --- | --- |
| Claude Code | Supported | Plugin marketplace, or skills in `~/.claude/skills` |
| Codex | Supported | Skills in `~/.codex/skills` |
| Gemini CLI | Supported | Native Agent Skills in `~/.gemini/skills` |
| Other Agent Skills tools | Should work | Copy a kit folder into the tool's skills directory, or use `npx skills add` |
| Any other agent | Supported | `agent-harness/LABKITS.md` as system or project context |
| macOS, Linux, WSL | Supported | `scripts/install.sh` (bash 3.2+, `unzip`, and `curl` for the one-liner) |
| Windows | Supported | `scripts/install.ps1` (Windows PowerShell 5.1 or PowerShell 7) |

Upgrading from an earlier install: Gemini CLI kits used to be installed as extensions under `~/.gemini/extensions`, which kept every kit's full text in context all the time. The installer now uses native skills and removes those old extensions when it finds them.

## Develop

Edit a kit under `skills/<category>/<kit>/`, then rebuild and check:

```bash
./scripts/package-skill.sh                  # rebuild .skill archives and skills/index.txt
./scripts/doctor.sh                         # validate frontmatter, archives, index, manifests
python3 -m unittest discover -s tests       # test the bundled helper scripts
```

`doctor.sh` fails when an archive is out of date, frontmatter is malformed, or a `SKILL.md` points at a file that is not there. CI runs these checks and a real install and uninstall on Linux, macOS, and Windows for every push and pull request.

```text
skills/                 kit sources, packaged .skill archives, and index.txt
.claude-plugin/         Claude Code marketplace manifest
agent-harness/          LABKITS.md, the condensed harness for any agent
scripts/                install.sh, install.ps1, doctor.sh, package-skill.sh
tests/                  tests for the bundled helper scripts
env/                    labkits.env.example
```

## Roadmap

- More kits: review writing, experiment reproduction, and related-work mapping.
- A benchmark harness that tests whether a kit improves researcher comprehension or decision quality.
- Tagged releases, so installs can pin a version of each kit.
- Verified install paths for more agents.

## Contributing

New kits, sharper instructions, and bug reports are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) covers the kit format, the packaging workflow, and how to add support for another agent. Please report security issues privately as described in [SECURITY.md](SECURITY.md). Changes are recorded in [CHANGELOG.md](CHANGELOG.md).

## Citation

If LabKits helps your research, you can cite it:

```bibtex
@software{chen_labkits_2026,
  author  = {Chen, Mark},
  title   = {{LabKits}: Research Operating Kits for {AI} Agents},
  year    = {2026},
  url     = {https://github.com/MarkCodering/LabKits},
  license = {MIT}
}
```

## License

[MIT](LICENSE) © 2026 Mark Chen. Use it, fork it, and build your own kits on top of it.
