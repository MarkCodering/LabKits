# Changelog

All notable changes to LabKits will be documented here.

## Unreleased

- Added native install support for Claude Code (`~/.claude/skills`) and Gemini CLI (`~/.gemini/extensions`, via a generated `gemini-extension.json` and `GEMINI.md`).
- Replaced the Codex-only installer logic with a data-driven harness registry in `scripts/install.sh` / `scripts/install.ps1`, so adding a future harness is a one-line registry entry plus an adapter instead of new branches.
- Standardized the per-skill `agents/<harness>.yaml` interface descriptor across all six kits (added `claude.yaml` and `gemini.yaml` alongside the existing `openai.yaml`), and gave the Cothinking kit an `agents/` directory for the first time.
- `scripts/doctor.sh` now validates that every skill ships all required `agents/*.yaml` files and reports install state across every registered harness, not just Codex.
- Documented how to add a new harness in `CONTRIBUTE.md`.

## 0.1.0 - 2026-07-08

- Published the initial LabKits project structure.
- Added the Cothinking paper-reading kit as source plus packaged `.skill` archive.
- Added the Math Knowledge Graph kit for dense mathematical statements, equations, proofs, and model explanations.
- Added the Agentic Solution Search kit for methodological solution-space exploration loops.
- Added the LaTeX Paper Writing kit for venue-ready manuscripts targeting Nature, Science, ICLR, ICML, and NeurIPS.
- Added the Fine-Tune Hyperparameter Search kit for reproducible ML tuning sweeps.
- Added the Hypothesis Experiment Loop kit for experiment design, optimization, and first-principles hypothesis revision.
- Added Unix and Windows installers.
- Added a generic agent harness for non-native skill environments.
- Added doctor and packaging scripts.
- Added README, contribution, security, and environment guidance.
