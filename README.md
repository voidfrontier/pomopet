# Pomopet

App todo + pomodoro dengan naga mini pixel art untuk macOS 14+. Pemakaian pribadi.

- Brief: [docs/BRIEF.md](docs/BRIEF.md)
- Keputusan tambahan: [docs/DECISIONS.md](docs/DECISIONS.md)
- Perubahan: [CHANGELOG.md](CHANGELOG.md) · [WHATS_NEW.md](WHATS_NEW.md) · alur PR & rilis: [docs/RELEASING.md](docs/RELEASING.md)

## Build

Project Xcode di-generate dari `project.yml` (XcodeGen) dan tidak di-commit.

```bash
brew install xcodegen
```

```bash
xcodegen generate
```

```bash
open Pomopet.xcodeproj
```

Di Xcode: scheme **Pomopet**, destination **My Mac**, lalu ⌘R.
Jalankan `xcodegen generate` lagi setiap ada file baru atau `project.yml` berubah.

Signing memakai "Sign to Run Locally" (tanpa akun Developer).
Dependensi (SPM): GRDB.swift, KeyboardShortcuts.

## Pemakaian

- **Pet**: geser bebas, menempel ke pinggir layar, posisi diingat per layar.
- **Klik pet**: panel timer + task. Tutup dengan Esc / klik di luar.
- **⌥⌘P**: tampilkan/sembunyikan pet (bisa diubah di Pengaturan).
- **Menu bar 🐾**: tampilkan/sembunyikan, reset posisi, Pengaturan (⌘,), keluar.
- **Task**: centang, tombol pindah list, double-click untuk ubah, klik kanan untuk menu,
  drag untuk urut ulang, hover → ▶︎ untuk fokus pada task itu.
- **Timer**: menit fokus dihitung walau di-stop (minimal 5 menit). Istirahat mulai otomatis.
- **Tumbuh**: telur → bayi (50 menit fokus) → remaja (750 menit).
- **Obrolan**: naga bertanya, berbagi fun fact, dan melucu lewat gelembung pixel
  (isi di [chatter.json](Pomopet/Resources/chatter.json), panduan [docs/CHATTER.md](docs/CHATTER.md)).
- **Agent coding**: Claude Code / Antigravity / script bisa memberi tahu naga lewat `pomopet://`
  (lihat [docs/AGENTS.md](docs/AGENTS.md)).
- **Interaksi**: elus (kursor bolak-balik di atas naga), klik 3× cepat, naga jalan-jalan saat santai,
  dan menegur + menjeda fokus kalau kamu tidak aktif.

Data: `~/Library/Application Support/Pomopet/pomopet.sqlite`.

### Pasang versi rilis

```bash
bash scripts/install-latest.sh
```

Lihat [docs/RELEASING.md](docs/RELEASING.md) untuk cara membuat rilis (Actions → Release → pilih major/minor/patch).
Sebaiknya jangan menjalankan build Xcode dan versi rilis bersamaan, karena bundle ID-nya sama.

### Jalankan saat login
`SMAppService` mendaftarkan app dari lokasi app saat ini. Build dari Xcode ada di
DerivedData, jadi untuk pemakaian harian salin `Pomopet.app` ke `/Applications`
(Product → Show Build Folder in Finder), jalankan dari sana, lalu aktifkan toggle-nya.

## Sprite

Sprite naga di `Pomopet/Resources/Sprites/` dibuat oleh script:

```bash
python3 tools/generate_sprites.py --preview /tmp/sprites-preview.png
```

Format: `dragon_<egg|baby|teen>_<idle|focus|sleep|happy|sad>.png`, 4 frame 32×32 horizontal.
Icon app dibuat dari sprite yang sama: `python3 tools/generate_icon.py` (output ke `Pomopet/Assets.xcassets/AppIcon.appiconset`).
Sprite gambar tangan bisa langsung menggantikan file-file ini selama formatnya sama.
Build Debug punya bagian "Debug: preview sprite" di Pengaturan untuk melihat semua tahap/mood.
