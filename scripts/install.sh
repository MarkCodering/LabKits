#!/usr/bin/env bash
# LabKits installer for macOS, Linux, and WSL.
#
#   curl -fsSL https://raw.githubusercontent.com/MarkCodering/LabKits/main/scripts/install.sh | bash
#   ./scripts/install.sh [--only <skill,skill>] [--list] [--uninstall]
#
# Run from a cloned checkout it installs the local files; piped from curl it
# downloads them from LABKITS_REPO_RAW.
set -euo pipefail

repo_raw="${LABKITS_REPO_RAW:-https://raw.githubusercontent.com/MarkCodering/LabKits/main}"
labkits_home="${LABKITS_HOME:-$HOME/.labkits}"
only="${LABKITS_SKILLS:-}"
action="install"

index_rel="skills/index.txt"
harness_rel="agent-harness/LABKITS.md"
marker_name=".labkits"

# Harness registry: name|HOME_ENV_VAR|default_home|skills_subdir|INSTALL_FLAG_ENV_VAR|default_flag
#
# Every harness here loads a plain Agent Skills directory (a folder holding
# SKILL.md), so supporting another one is a single new row. The install flag is
# "1" (always install), "0" (never install), or "auto" (install only when the
# harness home directory already exists on this machine).
harness_registry=(
  "claude|CLAUDE_HOME|${CLAUDE_CONFIG_DIR:-$HOME/.claude}|skills|LABKITS_INSTALL_CLAUDE|auto"
  "codex|CODEX_HOME|$HOME/.codex|skills|LABKITS_INSTALL_CODEX|auto"
  "gemini|GEMINI_HOME|$HOME/.gemini|skills|LABKITS_INSTALL_GEMINI|auto"
  "agents|LABKITS_AGENTS_HOME|$HOME/.agents|skills|LABKITS_INSTALL_AGENTS|0"
)

usage() {
  cat <<'EOF'
LabKits installer

Usage:
  install.sh [options]
  curl -fsSL <raw-url>/scripts/install.sh | bash -s -- [options]

Options:
  --only <names>   Install only these skills (comma-separated), e.g. --only cothinking,latex-paper-writing
  --list           List the available skills and exit
  --uninstall      Remove skills previously installed by LabKits (combine with --only to remove some)
  -h, --help       Show this help

Environment:
  LABKITS_HOME             Where archives and the generic harness go (default: ~/.labkits)
  LABKITS_REPO_RAW         Raw base URL to download from when not run from a checkout
  LABKITS_SKILLS           Same as --only
  LABKITS_INSTALL_CLAUDE   1 = always, 0 = never, auto = only if ~/.claude exists (default: auto)
  LABKITS_INSTALL_CODEX    Same, for ~/.codex (default: auto)
  LABKITS_INSTALL_GEMINI   Same, for ~/.gemini (default: auto)
  LABKITS_INSTALL_AGENTS   Same, for the shared ~/.agents/skills directory (default: 0)
  CLAUDE_HOME, CODEX_HOME, GEMINI_HOME, LABKITS_AGENTS_HOME
                           Override where each harness keeps its files
EOF
}

die() {
  echo "$1" >&2
  exit 1
}

while [ $# -gt 0 ]; do
  case "$1" in
    --only)
      [ $# -ge 2 ] || die "--only needs a comma-separated list of skill names"
      only="$2"
      shift 2
      ;;
    --only=*)
      only="${1#--only=}"
      shift
      ;;
    --list)
      action="list"
      shift
      ;;
    --uninstall)
      action="uninstall"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      usage >&2
      die "Unknown option: $1"
      ;;
  esac
done

# Use local files only when this script is a real file inside a checkout.
# Under `curl | bash` there is no script path, so everything is downloaded.
repo_root=""
script_path="${BASH_SOURCE[0]:-}"
if [ -n "$script_path" ] && [ -f "$script_path" ]; then
  repo_root="$(CDPATH='' cd -- "$(dirname -- "$script_path")/.." && pwd)"
fi

tmp_dir=""
cleanup() {
  if [ -n "$tmp_dir" ] && [ -d "$tmp_dir" ]; then
    rm -rf "$tmp_dir"
  fi
}
trap cleanup EXIT
tmp_dir="$(mktemp -d)"

need_command() {
  command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"
}

# fetch <repo-relative path> <destination>
fetch() {
  if [ -n "$repo_root" ] && [ -f "$repo_root/$1" ]; then
    cp "$repo_root/$1" "$2"
  else
    need_command curl
    curl -fsSL "$repo_raw/$1" -o "$2" || die "Could not download $repo_raw/$1"
  fi
}

# skill_version <SKILL.md>: print metadata.version from the frontmatter, or 0.0.0.
skill_version() {
  local version
  version="$(awk '
    /^---[[:space:]]*$/ { fences++; next }
    fences == 1 && /^[[:space:]]+version:/ { gsub(/["\047[:space:]]/, "", $2); print $2; exit }
    fences >= 2 { exit }
  ' "$1")"
  echo "${version:-0.0.0}"
}

# --- Resolve the skill list --------------------------------------------------

index_file="$tmp_dir/index.txt"
if [ "$action" = "uninstall" ] && [ -f "$labkits_home/$index_rel" ]; then
  # Prefer the index recorded at install time: it names what was installed.
  cp "$labkits_home/$index_rel" "$index_file"
else
  fetch "$index_rel" "$index_file"
fi

skill_archives=()
skill_names=()
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%%#*}"
  line="$(printf '%s' "$line" | tr -d '\r' | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
  [ -n "$line" ] || continue
  # The index may come from the network: accept only the expected path shape.
  if ! grep -Eq '^skills/[a-z0-9][a-z0-9-]*/[a-z0-9][a-z0-9-]*\.skill$' <<< "$line"; then
    die "Unexpected entry in $index_rel: $line"
  fi
  skill_archives+=("$line")
  skill_names+=("$(basename "$line" .skill)")
done < "$index_file"

[ "${#skill_archives[@]}" -gt 0 ] || die "No skills listed in $index_rel"

if [ "$action" = "list" ]; then
  echo "Available LabKits skills:"
  for skill_rel in "${skill_archives[@]}"; do
    printf '  %-34s %s\n' "$(basename "$skill_rel" .skill)" "$(basename "$(dirname "$skill_rel")")"
  done
  exit 0
fi

if [ -n "$only" ]; then
  wanted=()
  IFS=',' read -r -a requested <<EOF
$only
EOF
  for name in "${requested[@]}"; do
    name="$(printf '%s' "$name" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"
    [ -n "$name" ] || continue
    match=""
    for i in $(seq 0 $((${#skill_names[@]} - 1))); do
      if [ "${skill_names[$i]}" = "$name" ]; then
        match="${skill_archives[$i]}"
      fi
    done
    [ -n "$match" ] || die "Unknown skill: $name (available: ${skill_names[*]})"
    wanted+=("$match")
  done
  [ "${#wanted[@]}" -gt 0 ] || die "--only was given but named no skills"
  skill_archives=("${wanted[@]}")
fi

# --- Resolve harnesses -------------------------------------------------------

harness_count=${#harness_registry[@]}
harness_name=()
harness_dest=()
harness_gemini_home=""
for row in "${harness_registry[@]}"; do
  IFS='|' read -r h_name h_home_env h_home_default h_subdir h_flag_env h_flag_default <<EOF
$row
EOF
  home_value="${!h_home_env:-$h_home_default}"
  flag_value="${!h_flag_env:-$h_flag_default}"
  if [ "$flag_value" = "auto" ]; then
    if [ -d "$home_value" ]; then flag_value="1"; else flag_value="0"; fi
  fi
  harness_name+=("$h_name")
  if [ "$action" = "uninstall" ] || [ "$flag_value" = "1" ]; then
    harness_dest+=("$home_value/$h_subdir")
  else
    harness_dest+=("")
  fi
  if [ "$h_name" = "gemini" ]; then
    harness_gemini_home="$home_value"
  fi
done

# Earlier LabKits builds installed each skill as a Gemini CLI extension that kept the whole
# SKILL.md in context for every session. Gemini CLI now loads Agent Skills
# natively, so remove that generated extension when we find one.
remove_legacy_gemini_extension() {
  local legacy="$harness_gemini_home/extensions/$1"
  if [ -f "$legacy/gemini-extension.json" ] && [ -f "$legacy/GEMINI.md" ] && [ -f "$legacy/SKILL.md" ]; then
    rm -rf "$legacy"
    echo "Removed the old LabKits Gemini extension at $legacy"
  fi
}

# --- Uninstall ---------------------------------------------------------------

if [ "$action" = "uninstall" ]; then
  removed=0
  for skill_rel in "${skill_archives[@]}"; do
    skill_name="$(basename "$skill_rel" .skill)"
    for i in $(seq 0 $((harness_count - 1))); do
      target="${harness_dest[$i]}/$skill_name"
      if [ -f "$target/$marker_name" ]; then
        rm -rf "$target"
        echo "Removed $target"
        removed=$((removed + 1))
      elif [ -e "$target" ]; then
        echo "Skipped $target (no $marker_name marker, so LabKits did not install it; delete it by hand if you want it gone)"
      fi
    done
    remove_legacy_gemini_extension "$skill_name"
    rm -f "$labkits_home/$skill_rel"
  done

  if [ -z "$only" ]; then
    rm -f "$labkits_home/$index_rel" "$labkits_home/$harness_rel"
  fi
  # Drop directories this installer created, but only once they are empty.
  for dir in "$labkits_home"/skills/* "$labkits_home/skills" "$labkits_home/agent-harness" "$labkits_home"; do
    if [ -d "$dir" ]; then
      rmdir "$dir" 2>/dev/null || true
    fi
  done

  echo "LabKits uninstalled ($removed skill folder(s) removed)."
  exit 0
fi

# --- Install -----------------------------------------------------------------

need_command unzip

mkdir -p "$labkits_home/agent-harness" "$labkits_home/skills"
fetch "$harness_rel" "$labkits_home/agent-harness/LABKITS.md"
cp "$index_file" "$labkits_home/$index_rel"

installed_skills=""
for skill_rel in "${skill_archives[@]}"; do
  skill_name="$(basename "$skill_rel" .skill)"
  skill_archive="$tmp_dir/$skill_name.skill"
  fetch "$skill_rel" "$skill_archive"

  unzip -tq "$skill_archive" >/dev/null || die "Invalid skill archive: $skill_rel"
  # Every entry must live under <skill_name>/ so an archive cannot write elsewhere.
  entries="$(unzip -Z1 "$skill_archive")"
  if grep -qv "^$skill_name/" <<< "$entries"; then
    die "Skill archive $skill_rel contains entries outside $skill_name/"
  fi

  install_path="$labkits_home/$skill_rel"
  mkdir -p "$(dirname "$install_path")"
  cp "$skill_archive" "$install_path"

  extract_dir="$tmp_dir/extract-$skill_name"
  mkdir -p "$extract_dir"
  unzip -q "$skill_archive" -d "$extract_dir"
  version="$(skill_version "$extract_dir/$skill_name/SKILL.md")"
  printf 'skill=%s\nversion=%s\n' "$skill_name" "$version" > "$extract_dir/$skill_name/$marker_name"

  for i in $(seq 0 $((harness_count - 1))); do
    dest_root="${harness_dest[$i]}"
    [ -n "$dest_root" ] || continue
    mkdir -p "$dest_root"
    rm -rf "${dest_root:?}/$skill_name"
    cp -R "$extract_dir/$skill_name" "$dest_root/$skill_name"
    if [ "${harness_name[$i]}" = "gemini" ]; then
      remove_legacy_gemini_extension "$skill_name"
    fi
  done

  installed_skills="${installed_skills}
  - $skill_name $version"
done

harness_summary=""
for i in $(seq 0 $((harness_count - 1))); do
  if [ -n "${harness_dest[$i]}" ]; then
    harness_summary="${harness_summary}
  - ${harness_name[$i]}: ${harness_dest[$i]}"
  fi
done
if [ -z "$harness_summary" ]; then
  harness_summary="
  (none detected; set LABKITS_INSTALL_CLAUDE=1, LABKITS_INSTALL_CODEX=1, or
   LABKITS_INSTALL_GEMINI=1 to install anyway, or use the generic harness file above)"
fi

cat <<EOF
LabKits installed.

Home: $labkits_home
Skills:$installed_skills
Generic harness: $labkits_home/agent-harness/LABKITS.md
Installed for:$harness_summary

Start a new agent session, then try:
  Use LabKits Cothinking to walk me through this paper: https://arxiv.org/abs/...
  Use LabKits Math Knowledge Graph to unpack this equation at Ph.D level.
  Use LabKits Agentic Solution Search to explore this solution space methodically.
  Use LabKits Hypothesis Experiment Loop to test and revise this hypothesis.
  Use LabKits Fine-Tune Hyperparameter Search to tune this model under a small GPU budget.
  Use LabKits LaTeX Paper Writing to prepare this research for NeurIPS.
EOF
