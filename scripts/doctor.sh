#!/usr/bin/env bash
# Validate a LabKits checkout: skill sources, packaged archives, the skill
# index, the Claude Code marketplace manifest, and local install state.
# Exits non-zero when any check fails.
set -euo pipefail

repo_root="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
harness="$repo_root/agent-harness/LABKITS.md"
index_file="$repo_root/skills/index.txt"
marketplace="$repo_root/.claude-plugin/marketplace.json"

# Same harness registry as scripts/install.sh, kept in sync by hand: the
# installer has to stay a single standalone file for `curl | bash`.
# name|HOME_ENV_VAR|default_home|skills_subdir
harness_registry=(
  "claude|CLAUDE_HOME|${CLAUDE_CONFIG_DIR:-$HOME/.claude}|skills"
  "codex|CODEX_HOME|$HOME/.codex|skills"
  "gemini|GEMINI_HOME|$HOME/.gemini|skills"
  "agents|LABKITS_AGENTS_HOME|$HOME/.agents|skills"
)
required_agent_interfaces=(openai.yaml claude.yaml gemini.yaml)

ok=0

pass() {
  printf "PASS  %s\n" "$1"
}

fail() {
  printf "FAIL  %s\n" "$1"
  ok=1
}

info() {
  printf "INFO  %s\n" "$1"
}

# frontmatter_value <SKILL.md> <key>: print a top-level frontmatter value.
frontmatter_value() {
  awk -v key="$2" '
    /^---[[:space:]]*$/ { fences++; next }
    fences >= 2 { exit }
    fences == 1 && index($0, key ":") == 1 {
      value = substr($0, length(key) + 2)
      sub(/^[[:space:]]+/, "", value)
      sub(/[[:space:]]+$/, "", value)
      print value
      exit
    }
  ' "$1"
}

case "$(uname -s 2>/dev/null || echo unknown)" in
  Darwin|Linux) pass "supported Unix-like OS" ;;
  *) fail "unsupported or unrecognized OS for doctor.sh; use scripts/install.ps1 on Windows" ;;
esac

have_unzip=0
if command -v unzip >/dev/null 2>&1; then
  have_unzip=1
  pass "unzip is available"
else
  fail "unzip is missing"
fi
if command -v zip >/dev/null 2>&1; then
  pass "zip is available"
else
  fail "zip is missing; package-skill.sh needs it"
fi

if [ -f "$harness" ]; then pass "agent harness exists"; else fail "missing $harness"; fi
if [ -f "$marketplace" ]; then pass "Claude Code marketplace manifest exists"; else fail "missing $marketplace"; fi

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

skill_count=0
expected_index="$tmp_dir/expected-index.txt"
: > "$expected_index"

for source_dir in "$repo_root"/skills/*/*; do
  if [ ! -d "$source_dir" ]; then
    continue
  fi

  skill_name="$(basename "$source_dir")"
  category_name="$(basename "$(dirname "$source_dir")")"
  skill_rel="skills/$category_name/$skill_name"
  skill_md="$source_dir/SKILL.md"
  archive="$source_dir.skill"

  if [ ! -f "$skill_md" ]; then
    fail "$skill_name is missing SKILL.md"
    continue
  fi
  skill_count=$((skill_count + 1))
  echo "$skill_rel.skill" >> "$expected_index"

  # Frontmatter: the fields the Agent Skills format and the installers rely on.
  if [ "$(head -n 1 "$skill_md")" != "---" ]; then
    fail "$skill_name SKILL.md does not start with YAML frontmatter"
  fi
  fm_name="$(frontmatter_value "$skill_md" name)"
  fm_description="$(frontmatter_value "$skill_md" description)"
  fm_license="$(frontmatter_value "$skill_md" license)"
  if [ "$fm_name" = "$skill_name" ] && grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' <<< "$fm_name" && [ "${#fm_name}" -le 64 ]; then
    pass "$skill_name frontmatter name matches its directory"
  else
    fail "$skill_name frontmatter name must equal the directory name (lowercase letters, digits, hyphens; max 64 chars), got '$fm_name'"
  fi
  if [ -n "$fm_description" ] && [ "${#fm_description}" -le 1024 ]; then
    pass "$skill_name frontmatter description is 1-1024 chars (${#fm_description})"
  else
    fail "$skill_name frontmatter description must be 1-1024 chars, got ${#fm_description}"
  fi
  if [ -n "$fm_license" ]; then
    pass "$skill_name declares license $fm_license"
  else
    fail "$skill_name frontmatter is missing a license field"
  fi
  if grep -Eq '^[[:space:]]+version:[[:space:]]*"?[0-9]+\.[0-9]+\.[0-9]+"?[[:space:]]*$' "$skill_md"; then
    pass "$skill_name declares metadata.version"
  else
    fail "$skill_name frontmatter is missing metadata.version (e.g. version: \"0.2.0\")"
  fi

  # Files that SKILL.md points at must ship with the skill.
  missing_ref=0
  while IFS= read -r ref; do
    if [ ! -e "$source_dir/$ref" ]; then
      fail "$skill_name SKILL.md references $ref, which does not exist"
      missing_ref=1
    fi
  done < <(grep -Eo '(references|scripts|assets)/[A-Za-z0-9_./-]+\.[A-Za-z0-9]+' "$skill_md" | sort -u)
  [ "$missing_ref" = "0" ] && pass "$skill_name bundled file references resolve"

  for interface_file in "${required_agent_interfaces[@]}"; do
    if [ -f "$source_dir/agents/$interface_file" ]; then
      pass "$skill_name has agents/$interface_file"
    else
      fail "$skill_name is missing agents/$interface_file"
    fi
  done

  if [ -f "$marketplace" ]; then
    if grep -Fq "\"./$skill_rel\"" "$marketplace"; then
      pass "$skill_name is listed in the marketplace manifest"
    else
      fail "$skill_name is not listed in .claude-plugin/marketplace.json (add \"./$skill_rel\")"
    fi
  fi

  if [ ! -f "$archive" ]; then
    fail "$skill_name has no packaged archive; run scripts/package-skill.sh"
    continue
  fi
  if [ "$have_unzip" = "1" ]; then
    if unzip -tq "$archive" >/dev/null 2>&1; then
      pass "$skill_name archive integrity"
      extract_dir="$tmp_dir/$skill_name"
      mkdir -p "$extract_dir"
      unzip -q "$archive" -d "$extract_dir"
      if diff -r -x "__pycache__" -x ".DS_Store" -x "*.pyc" "$source_dir" "$extract_dir/$skill_name" >/dev/null 2>&1; then
        pass "$skill_name archive matches its source"
      else
        fail "$skill_name archive is out of date; run scripts/package-skill.sh"
      fi
    else
      fail "$skill_name archive failed unzip validation"
    fi
  fi
done

if [ "$skill_count" -gt 0 ]; then
  pass "found $skill_count skill(s)"
else
  fail "no skills found under $repo_root/skills"
fi

for archive in "$repo_root"/skills/*/*.skill; do
  if [ -f "$archive" ] && [ ! -f "${archive%.skill}/SKILL.md" ]; then
    fail "orphan archive without source: ${archive#"$repo_root"/}"
  fi
done

if [ -f "$index_file" ]; then
  if grep -v '^[[:space:]]*#' "$index_file" | grep -v '^[[:space:]]*$' | LC_ALL=C sort | diff - <(LC_ALL=C sort "$expected_index") >/dev/null; then
    pass "skills/index.txt lists every skill"
  else
    fail "skills/index.txt is out of date; run scripts/package-skill.sh"
  fi
else
  fail "missing skills/index.txt; run scripts/package-skill.sh"
fi

if command -v python3 >/dev/null 2>&1; then
  for script in "$repo_root"/skills/*/*/scripts/*.py; do
    [ -f "$script" ] || continue
    if python3 -c 'import ast, sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' "$script" 2>/dev/null; then
      pass "${script#"$repo_root"/} parses"
    else
      fail "${script#"$repo_root"/} has a syntax error"
    fi
  done
else
  info "python3 not found; skipped helper-script syntax checks"
fi

for row in "${harness_registry[@]}"; do
  IFS='|' read -r h_name h_home_env h_home_default h_subdir <<EOF
$row
EOF
  h_dest="${!h_home_env:-$h_home_default}/$h_subdir"
  installed=0
  for skill_md in "$repo_root"/skills/*/*/SKILL.md; do
    [ -f "$skill_md" ] || continue
    if [ -f "$h_dest/$(basename "$(dirname "$skill_md")")/SKILL.md" ]; then
      installed=$((installed + 1))
    fi
  done
  info "$h_name: $installed/$skill_count skill(s) installed at $h_dest"
done

exit "$ok"
