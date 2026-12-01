#!/usr/bin/env bash
# Cek PR ke main:
#  1. CHANGELOG.md wajib menambah minimal satu entri (baris "- ...").
#  2. WHATS_NEW.md opsional; kalau kode app berubah tanpa WHATS_NEW, beri peringatan saja.
#  3. Kalau MARKETING_VERSION di project.yml berubah, CHANGELOG.md dan WHATS_NEW.md
#     wajib punya heading "## [<versi>]".
# Label "skip-changelog" melewati cek 1 dan 2.
#
# Env: BASE_SHA, HEAD_SHA, SKIP ("true"/"false")
set -euo pipefail

: "${BASE_SHA:?}" "${HEAD_SHA:?}"
SKIP="${SKIP:-false}"
status=0

changed_files=$(git diff --name-only "$BASE_SHA" "$HEAD_SHA")

# Apakah diff file ini menambah baris bullet ("- ...")?
adds_entry() {
  git diff "$BASE_SHA" "$HEAD_SHA" -- "$1" | grep -qE '^\+[[:space:]]*- '
}

if [[ "$SKIP" == "true" ]]; then
  echo "Label skip-changelog: cek entri dilewati."
else
  if adds_entry CHANGELOG.md; then
    echo "✓ CHANGELOG.md punya entri baru."
  else
    echo "::error file=CHANGELOG.md::PR ke main wajib menambah entri di CHANGELOG.md (bagian [Unreleased]). Pakai label 'skip-changelog' kalau memang tidak perlu."
    status=1
  fi

  if adds_entry WHATS_NEW.md; then
    echo "✓ WHATS_NEW.md punya entri baru."
  elif grep -qE '^Pomopet/' <<<"$changed_files"; then
    echo "::warning file=WHATS_NEW.md::Kode app berubah tapi WHATS_NEW.md tidak. Tambahkan entri kalau perubahan ini perlu diketahui pengguna."
  fi
fi

version_of() {
  sed -nE 's/^[[:space:]]*MARKETING_VERSION:[[:space:]]*"?([^"[:space:]]+)"?.*/\1/p' | head -1
}
old_version=$(git show "$BASE_SHA:project.yml" 2>/dev/null | version_of || true)
new_version=$(version_of < project.yml)

if [[ -n "$new_version" && "$new_version" != "$old_version" ]]; then
  echo "Versi berubah: ${old_version:-?} → $new_version"
  for f in CHANGELOG.md WHATS_NEW.md; do
    if grep -qF "## [$new_version]" "$f"; then
      echo "✓ $f punya bagian [$new_version]."
    else
      echo "::error file=$f::Versi naik ke $new_version tapi $f belum punya heading '## [$new_version]'."
      status=1
    fi
  done
fi

exit $status
