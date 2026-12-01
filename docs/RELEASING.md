# Alur kerja dan rilis

## Setiap PR ke `main`

1. Tambahkan entri di `CHANGELOG.md` bagian `## [Unreleased]`, di bawah `### Added`, `### Changed`, `### Fixed`, atau `### Removed`. **Wajib.**
2. Kalau perubahan perlu diketahui pengguna, tambahkan juga entri di `WHATS_NEW.md` bagian `## [Unreleased]`, dengan bahasa pengguna, bukan bahasa teknis.
3. PR yang memang tidak perlu entri (typo, perubahan CI internal) diberi label `skip-changelog`.

## CI

| Workflow | Kapan | Isi |
|---|---|---|
| `Changelog` | PR ke `main` | Wajib ada entri baru di CHANGELOG. Peringatan kalau kode app berubah tanpa WHATS_NEW. Kalau versi naik, kedua file wajib punya `## [versi]`. |
| `Build` | PR ke `main`, push ke `main`, manual | `xcodegen generate` lalu `xcodebuild` (Debug, tanpa signing) di macOS. |
| `Sprites` | PR yang mengubah sprite/generator | Sprite di repo harus sama dengan hasil `tools/generate_sprites.py`. |

## Rilis versi baru

1. Naikkan `MARKETING_VERSION` (dan `CURRENT_PROJECT_VERSION`) di `project.yml`.
2. Di `CHANGELOG.md` dan `WHATS_NEW.md`, ganti `## [Unreleased]` menjadi `## [x.y.z] - YYYY-MM-DD`, lalu tambahkan `## [Unreleased]` kosong di atasnya.
3. Buka PR ke `main`. CI mengecek kedua file punya heading versi baru.
