#!/usr/bin/env bash
# Naikkan versi untuk rilis:
#  - MARKETING_VERSION (major/minor/patch) dan CURRENT_PROJECT_VERSION (+1) di project.yml
#  - "## [Unreleased]" di CHANGELOG.md dan WHATS_NEW.md jadi "## [x.y.z] - tanggal",
#    dengan "## [Unreleased]" kosong baru di atasnya
# Mencetak versi baru ke stdout.
#
#   scripts/bump-version.sh <major|minor|patch> [YYYY-MM-DD]
set -euo pipefail

kind="${1:?pakai: bump-version.sh <major|minor|patch> [tanggal]}"
date="${2:-$(date -u +%Y-%m-%d)}"

current=$(sed -nE 's/^[[:space:]]*MARKETING_VERSION:[[:space:]]*"?([0-9]+\.[0-9]+\.[0-9]+)"?.*/\1/p' project.yml | head -1)
build=$(sed -nE 's/^[[:space:]]*CURRENT_PROJECT_VERSION:[[:space:]]*"?([0-9]+)"?.*/\1/p' project.yml | head -1)
[[ -n "$current" && -n "$build" ]] || { echo "::error::MARKETING_VERSION/CURRENT_PROJECT_VERSION tidak ditemukan di project.yml" >&2; exit 1; }

IFS=. read -r major minor patch <<<"$current"
case "$kind" in
  major) major=$((major + 1)); minor=0; patch=0 ;;
  minor) minor=$((minor + 1)); patch=0 ;;
  patch) patch=$((patch + 1)) ;;
  *) echo "::error::Jenis versi harus major, minor, atau patch (bukan '$kind')" >&2; exit 2 ;;
esac
new="$major.$minor.$patch"
new_build=$((build + 1))

if git rev-parse -q --verify "refs/tags/v$new" >/dev/null; then
  echo "::error::Tag v$new sudah ada" >&2
  exit 1
fi

unreleased() {
  awk '/^## \[Unreleased\]/ { f = 1; next } /^## \[/ { f = 0 } f' "$1"
}
if ! unreleased CHANGELOG.md | grep -qE '^[[:space:]]*- '; then
  echo "::error::Bagian [Unreleased] di CHANGELOG.md kosong; tidak ada yang bisa dirilis." >&2
  exit 1
fi

# project.yml
perl -pi -e "s/^(\s*MARKETING_VERSION:\s*).*/\${1}\"$new\"/; s/^(\s*CURRENT_PROJECT_VERSION:\s*).*/\${1}\"$new_build\"/" project.yml

# CHANGELOG.md / WHATS_NEW.md
release_section() {
  local file="$1" filler="$2"
  awk -v new="$new" -v date="$date" -v filler="$filler" '
    !done && /^## \[Unreleased\][[:space:]]*$/ {
      print; print ""; print "## [" new "] - " date
      inrel = 1; done = 1; bullets = 0; next
    }
    inrel && /^## \[/ {
      if (!bullets && filler != "") { print filler; print "" }
      inrel = 0
    }
    inrel && /^[[:space:]]*- / { bullets = 1 }
    { print }
    END { if (inrel && !bullets && filler != "") print filler }
  ' "$file" > "$file.tmp"
  mv "$file.tmp" "$file"
}
release_section CHANGELOG.md ""
release_section WHATS_NEW.md "- Perbaikan kecil dan peningkatan di balik layar."

echo "$new"
