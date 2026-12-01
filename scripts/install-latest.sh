#!/usr/bin/env bash
# Unduh rilis Pomopet terbaru dari GitHub dan pasang ke /Applications.
#
#   bash scripts/install-latest.sh          # update kalau ada versi baru
#   bash scripts/install-latest.sh --force  # pasang ulang walau versinya sama
set -euo pipefail

REPO="voidfrontier/pomopet"
APP="/Applications/Pomopet.app"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Mencari rilis terbaru…"
json=$(curl -fsSL "https://api.github.com/repos/$REPO/releases/latest") || {
  echo "Belum ada rilis, atau GitHub tidak bisa dihubungi." >&2
  exit 1
}
tag=$(printf '%s\n' "$json" | sed -nE 's/.*"tag_name":[[:space:]]*"([^"]+)".*/\1/p' | head -1)
url=$(printf '%s\n' "$json" | sed -nE 's/.*"browser_download_url":[[:space:]]*"([^"]+\.zip)".*/\1/p' | head -1)
[[ -n "$tag" && -n "$url" ]] || { echo "File .zip tidak ditemukan di rilis terbaru." >&2; exit 1; }
latest="${tag#v}"

installed=$(defaults read "$APP/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "belum ada")
echo "Terpasang: $installed · Terbaru: $latest"
if [[ "$installed" == "$latest" && "${1:-}" != "--force" ]]; then
  echo "Sudah versi terbaru."
  exit 0
fi

curl -fL --progress-bar -o "$tmp/Pomopet.zip" "$url"
if curl -fsSL -o "$tmp/Pomopet.zip.sha256" "$url.sha256"; then
  expected=$(awk '{print $1}' "$tmp/Pomopet.zip.sha256")
  actual=$(shasum -a 256 "$tmp/Pomopet.zip" | awk '{print $1}')
  [[ "$expected" == "$actual" ]] || { echo "Checksum tidak cocok, instalasi dibatalkan." >&2; exit 1; }
  echo "Checksum cocok."
fi

ditto -x -k "$tmp/Pomopet.zip" "$tmp/out"
[[ -d "$tmp/out/Pomopet.app" ]] || { echo "Pomopet.app tidak ada di dalam zip." >&2; exit 1; }

# Tutup app lama (data di ~/Library/Application Support/Pomopet tidak tersentuh).
osascript -e 'quit app "Pomopet"' >/dev/null 2>&1 || true
sleep 1
pkill -x Pomopet 2>/dev/null || true

rm -rf "$APP"
ditto "$tmp/out/Pomopet.app" "$APP"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true

open "$APP"
echo "Pomopet $latest terpasang di $APP."
