#!/usr/bin/env bash
# Susun catatan rilis GitHub untuk satu versi dari WHATS_NEW.md + CHANGELOG.md.
#
#   scripts/release-notes.sh 0.2.0 > release-notes.md
set -euo pipefail
version="${1:?pakai: release-notes.sh <versi>}"

section() {
  awk -v head="## [$version]" 'index($0, head) == 1 { f = 1; next } /^## \[/ { f = 0 } f' "$1" |
    sed -e '/./,$!d'   # buang baris kosong di awal
}

cat <<NOTES
## Yang baru

$(section WHATS_NEW.md)

<details>
<summary>Detail teknis (CHANGELOG)</summary>

$(section CHANGELOG.md)

</details>

## Instal / update

Dari clone repo:

\`\`\`bash
bash scripts/install-latest.sh
\`\`\`

Atau manual: unduh \`Pomopet-$version.zip\`, ekstrak, pindahkan \`Pomopet.app\` ke \`/Applications\`.
App ini tidak dinotarisasi, jadi saat pertama dibuka buka **System Settings → Privacy & Security → Open Anyway**,
atau jalankan \`xattr -dr com.apple.quarantine /Applications/Pomopet.app\`.
NOTES
