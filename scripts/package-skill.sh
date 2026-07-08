#!/usr/bin/env bash
set -euo pipefail

repo_root="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v zip >/dev/null 2>&1; then
  echo "Missing required command: zip" >&2
  exit 1
fi

found=0
for source_dir in "$repo_root"/skills/*/*; do
  if [ ! -d "$source_dir" ] || [ ! -f "$source_dir/SKILL.md" ]; then
    continue
  fi

  found=1
  category_dir="$(dirname "$source_dir")"
  skill_name="$(basename "$source_dir")"
  archive="$category_dir/$skill_name.skill"
  tmp_archive="$archive.tmp"

  rm -f "$tmp_archive"
  (
    cd "$category_dir"
    zip -qr "$tmp_archive" "$skill_name" \
      -x "*/__pycache__/*" \
      -x "*.pyc" \
      -x "*.pyo" \
      -x "*/.DS_Store"
  )
  mv "$tmp_archive" "$archive"
  echo "Wrote $archive"
done

if [ "$found" = "0" ]; then
  echo "No skill source directories found under $repo_root/skills" >&2
  exit 1
fi
