# Changelog

Semua perubahan penting (teknis) dicatat di sini. Hal yang perlu diketahui pengguna ditulis di [WHATS_NEW.md](WHATS_NEW.md).

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/). Nomor versi mengikuti `MARKETING_VERSION` di `project.yml`.

## [Unreleased]

### Added
- Icon app (bayi naga di latar teal) di `Pomopet/Assets.xcassets/AppIcon.appiconset`, dibuat oleh `tools/generate_icon.py`.
- Workflow Sprites juga mengecek icon sinkron dengan generator (`generate_icon.py --check`).

### Changed
- `__pycache__/` diabaikan git.

## [0.2.0] - 2026-12-01

### Added
- CI: cek entri CHANGELOG/WHATS_NEW di setiap PR ke `main`, build app macOS, dan cek sprite sinkron dengan generator.
- Template PR dan panduan rilis (`docs/RELEASING.md`).
- `tools/generate_sprites.py --check` untuk CI.
- Workflow Release manual (pilih major/minor/patch): naikkan versi, pindahkan `[Unreleased]`, build Release universal dengan signing ad-hoc, push commit + tag `vX.Y.Z` ke `main`, dan buat GitHub Release berisi zip + sha256.
- `scripts/install-latest.sh` untuk mengunduh dan memasang rilis terbaru ke `/Applications`.
- `CFBundleShortVersionString`/`CFBundleVersion` diambil dari `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION`.

### Changed
- Action GitHub dinaikkan ke versi berbasis Node 24 (checkout v5, cache v5, upload-artifact v6, setup-python v6).

## [0.1.0] - 2026-12-01

### Added
- Project XcodeGen (macOS 14+, tanpa ikon Dock, signing lokal), dependensi GRDB dan KeyboardShortcuts.
- Jendela pet `NSPanel` floating di atas semua app dan Space, bisa digeser, menempel ke pinggir, posisi diingat per layar.
- Panel task (klik pet): list Hari ini dan Nanti, tambah/ubah/hapus/centang/pindah/urut ulang, SQLite via GRDB.
- Timer pomodoro: fokus/istirahat bisa diatur, pause tidak mengakhiri sesi, auto-pause saat Mac tidur/terkunci, sesi < 5 menit diabaikan, riwayat sesi di tabel `focusSession`.
- Notifikasi lokal dengan cadangan suara.
- Batas hari yang bisa diatur (default 04:00), task selesai disembunyikan setelah ganti hari, penanda "tertunda N hari".
- Mood pet (idle, fokus, tidur, senang, murung) dan tahap tumbuh (telur, bayi, remaja) yang tidak pernah mundur.
- Shortcut global (default ⌥⌘P), `sharingType = .none`, jendela Pengaturan, jalankan saat login.
- Sprite naga pixel art (3 tahap × 5 mood × 4 frame) dari `tools/generate_sprites.py`.
