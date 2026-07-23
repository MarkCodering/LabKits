#!/usr/bin/env bash
set -euo pipefail

repo_raw="${LABKITS_REPO_RAW:-https://raw.githubusercontent.com/mindify-ai/LabKits/main}"
labkits_home="${LABKITS_HOME:-$HOME/.labkits}"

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

# Harness registry: name:HOME_ENV_VAR:default_home:skills_subdir:adapter:INSTALL_FLAG_ENV_VAR
#
# To add a new native harness, append one row here and implement its adapter
# (see install_copy_adapter / install_gemini_adapter below) if "copy" does not
# fit. No other part of this script needs to change.
harness_registry=(
  "codex:CODEX_HOME:$HOME/.codex:skills:copy:LABKITS_INSTALL_CODEX"
  "claude:CLAUDE_HOME:$HOME/.claude:skills:copy:LABKITS_INSTALL_CLAUDE"
  "gemini:GEMINI_HOME:$HOME/.gemini:extensions:gemini_extension:LABKITS_INSTALL_GEMINI"
)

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

# install_copy_adapter: expand the skill archive as-is into <home>/<subdir>/<skill_name>.
# Used by harnesses (Codex, Claude Code) that natively load a SKILL.md-rooted directory.
install_copy_adapter() {
  local home_dir="$1" subdir="$2" skill_name="$3" skill_archive="$4"
  local dest_root="$home_dir/$subdir"
  rm -rf "${dest_root:?}/$skill_name"
  unzip -q "$skill_archive" -d "$dest_root"
}

# install_gemini_adapter: materialize a Gemini CLI extension directory.
# Gemini CLI extensions need a gemini-extension.json manifest at the extension
# root and a context file (GEMINI.md); we generate both from the skill's
# SKILL.md and ship the rest of the skill directory (references/, scripts/,
# agents/) alongside it so relative paths mentioned in the instructions still
# resolve.
install_gemini_adapter() {
  local home_dir="$1" subdir="$2" skill_name="$3" skill_archive="$4"
  local dest_root="$home_dir/$subdir"
  local ext_dir="$dest_root/$skill_name"
  local extract_dir="$tmp_dir/gemini-$skill_name"

  rm -rf "$ext_dir" "$extract_dir"
  mkdir -p "$ext_dir" "$extract_dir"
  unzip -q "$skill_archive" -d "$extract_dir"

  local skill_source_dir="$extract_dir/$skill_name"
  cp -R "$skill_source_dir"/. "$ext_dir"/

  awk '
    NR == 1 && $0 == "---" { in_frontmatter = 1; next }
    in_frontmatter && $0 == "---" { in_frontmatter = 0; next }
    in_frontmatter { next }
    { print }
  ' "$skill_source_dir/SKILL.md" > "$ext_dir/GEMINI.md"

  cat > "$ext_dir/gemini-extension.json" <<JSON
{
  "name": "$skill_name",
  "version": "1.0.0",
  "contextFileName": "GEMINI.md"
}
JSON
}

run_adapter() {
  local adapter="$1"; shift
  case "$adapter" in
    copy) install_copy_adapter "$@" ;;
    gemini_extension) install_gemini_adapter "$@" ;;
    *)
      echo "Unknown harness adapter: $adapter" >&2
      exit 1
      ;;
  esac
}

local_harness="$repo_root/$harness_rel"
mkdir -p "$labkits_home/agent-harness"

if [ -f "$local_harness" ]; then
  cp "$local_harness" "$labkits_home/agent-harness/LABKITS.md"
else
  need_command curl
  curl -fsSL "$repo_raw/$harness_rel" -o "$labkits_home/agent-harness/LABKITS.md"
fi

# Resolve which harnesses are enabled and where each installs to, before
# touching any skill archives.
harness_count=${#harness_registry[@]}
harness_enabled=()
harness_home=()
for row in "${harness_registry[@]}"; do
  IFS=':' read -r h_name h_home_env h_home_default h_subdir h_adapter h_flag_env <<EOF
$row
EOF
  flag_value="${!h_flag_env:-1}"
  home_value="${!h_home_env:-$h_home_default}"
  harness_enabled+=("$flag_value")
  harness_home+=("$home_value")
  if [ "$flag_value" = "1" ]; then
    mkdir -p "$home_value/$h_subdir"
  fi
done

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

  for i in $(seq 0 $((harness_count - 1))); do
    if [ "${harness_enabled[$i]}" != "1" ]; then
      continue
    fi
    IFS=':' read -r h_name h_home_env h_home_default h_subdir h_adapter h_flag_env <<EOF
${harness_registry[$i]}
EOF
    run_adapter "$h_adapter" "${harness_home[$i]}" "$h_subdir" "$skill_name" "$skill_archive"
  done
done

harness_summary=""
for i in $(seq 0 $((harness_count - 1))); do
  IFS=':' read -r h_name h_home_env h_home_default h_subdir h_adapter h_flag_env <<EOF
${harness_registry[$i]}
EOF
  if [ "${harness_enabled[$i]}" = "1" ]; then
    harness_summary="${harness_summary}
  - $h_name: ${harness_home[$i]}/$h_subdir"
  fi
done

cat <<EOF
LabKits installed.

Home: $labkits_home
Skills:$installed_skills
Agent harness: $labkits_home/agent-harness/LABKITS.md
Native harnesses:$harness_summary

Try:
  Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/...
  Use LabKits Math Knowledge Graph to unpack this equation at Ph.D level.
  Use LabKits Agentic Solution Search to explore this solution space methodically.
  Use LabKits LaTeX Paper Writing to prepare this research for NeurIPS.
  Use LabKits Fine-Tune Hyperparameter Search to tune this model under a small GPU budget.
  Use LabKits Hypothesis Experiment Loop to test and revise this hypothesis.
EOF
