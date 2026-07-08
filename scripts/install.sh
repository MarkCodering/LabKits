#!/usr/bin/env bash
set -euo pipefail

repo_raw="${LABKITS_REPO_RAW:-https://raw.githubusercontent.com/mindify-ai/LabKits/main}"
labkits_home="${LABKITS_HOME:-$HOME/.labkits}"
codex_home="${CODEX_HOME:-$HOME/.codex}"
install_codex="${LABKITS_INSTALL_CODEX:-1}"

script_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"
repo_root="$(CDPATH= cd -- "$script_dir/.." 2>/dev/null && pwd || pwd)"

skill_archives=(
  "skills/paper-reading/cothinking.skill"
  "skills/math-understanding/math-knowledge-graph.skill"
  "skills/agentic-simulation/agentic-solution-search.skill"
  "skills/paper-writing/latex-paper-writing.skill"
  "skills/ml-training/fine-tune-hyperparameter-search.skill"
  "skills/experiment-design/hypothesis-experiment-loop.skill"
)
harness_rel="agent-harness/LABKITS.md"

tmp_dir=""
cleanup() {
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT

need_command() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

need_command unzip

local_harness="$repo_root/$harness_rel"
mkdir -p "$labkits_home/agent-harness"

if [ -f "$local_harness" ]; then
  cp "$local_harness" "$labkits_home/agent-harness/LABKITS.md"
else
  need_command curl
  curl -fsSL "$repo_raw/$harness_rel" -o "$labkits_home/agent-harness/LABKITS.md"
fi

if [ "$install_codex" = "1" ]; then
  mkdir -p "$codex_home/skills"
fi

tmp_dir="$(mktemp -d)"
installed_skills=""

for skill_rel in "${skill_archives[@]}"; do
  local_skill="$repo_root/$skill_rel"
  skill_archive="$local_skill"

  if [ ! -f "$local_skill" ]; then
    need_command curl
    skill_archive="$tmp_dir/$(basename "$skill_rel")"
    curl -fsSL "$repo_raw/$skill_rel" -o "$skill_archive"
  fi

  if ! unzip -tq "$skill_archive" >/dev/null; then
    echo "Invalid skill archive: $skill_archive" >&2
    exit 1
  fi

  install_path="$labkits_home/$skill_rel"
  mkdir -p "$(dirname "$install_path")"
  cp "$skill_archive" "$install_path"

  skill_name="$(basename "$skill_rel" .skill)"
  installed_skills="${installed_skills}
  - $skill_name"

  if [ "$install_codex" = "1" ]; then
    rm -rf "$codex_home/skills/$skill_name"
    unzip -q "$skill_archive" -d "$codex_home/skills"
  fi
done

cat <<EOF
LabKits installed.

Home: $labkits_home
Skills:$installed_skills
Agent harness: $labkits_home/agent-harness/LABKITS.md
Codex skills: $codex_home/skills

Try:
  Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/...
  Use LabKits Math Knowledge Graph to unpack this equation at Ph.D level.
  Use LabKits Agentic Solution Search to explore this solution space methodically.
  Use LabKits LaTeX Paper Writing to prepare this research for NeurIPS.
  Use LabKits Fine-Tune Hyperparameter Search to tune this model under a small GPU budget.
  Use LabKits Hypothesis Experiment Loop to test and revise this hypothesis.
EOF
