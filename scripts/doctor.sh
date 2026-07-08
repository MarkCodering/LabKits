#!/usr/bin/env bash
set -euo pipefail

repo_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
harness="$repo_root/agent-harness/LABKITS.md"
codex_home="${CODEX_HOME:-$HOME/.codex}"

ok=0

pass() {
  printf "PASS  %s\n" "$1"
}

fail() {
  printf "FAIL  %s\n" "$1"
  ok=1
}

case "$(uname -s 2>/dev/null || echo unknown)" in
  Darwin|Linux) pass "supported Unix-like OS" ;;
  *) fail "unsupported or unrecognized OS for doctor.sh; use scripts/install.ps1 on Windows" ;;
esac

command -v unzip >/dev/null 2>&1 && pass "unzip is available" || fail "unzip is missing"
command -v zip >/dev/null 2>&1 && pass "zip is available" || fail "zip is missing; package-skill.sh needs it"

[ -f "$harness" ] && pass "agent harness exists" || fail "missing $harness"

archive_count=0
for skill_archive in "$repo_root"/skills/*/*.skill; do
  if [ ! -f "$skill_archive" ]; then
    continue
  fi

  archive_count=$((archive_count + 1))
  skill_name="$(basename "$skill_archive" .skill)"
  source_dir="$(dirname "$skill_archive")/$skill_name"

  [ -f "$source_dir/SKILL.md" ] && pass "$skill_name source exists" || fail "missing $source_dir/SKILL.md"

  if command -v unzip >/dev/null 2>&1; then
    unzip -tq "$skill_archive" >/dev/null && pass "$skill_name archive integrity" || fail "$skill_name archive failed unzip validation"
    unzip -l "$skill_archive" | grep -q "$skill_name/SKILL.md" && pass "$skill_name archive contains SKILL.md" || fail "$skill_name archive does not contain $skill_name/SKILL.md"
  fi
done

[ "$archive_count" -gt 0 ] && pass "found $archive_count skill archive(s)" || fail "no .skill archives found under $repo_root/skills"

for skill_dir in "$repo_root"/skills/*/*; do
  if [ -d "$skill_dir" ] && [ -f "$skill_dir/SKILL.md" ]; then
    skill_name="$(basename "$skill_dir")"
    if [ -d "$codex_home/skills/$skill_name" ]; then
      pass "Codex skill appears installed at $codex_home/skills/$skill_name"
    else
      printf "INFO  Codex skill is not installed at %s/skills/%s\n" "$codex_home" "$skill_name"
    fi
  fi
done

exit "$ok"
