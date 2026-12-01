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
| `Release` | Manual (pilih major/minor/patch) | Lihat di bawah. |

## Rilis versi baru

Rilis dibuat oleh workflow **Release**, dijalankan manual:

1. GitHub → **Actions** → **Release** → **Run workflow**, branch `main`.
2. Pilih jenis kenaikan versi:
   - **patch** (0.1.0 → 0.1.1): perbaikan bug
   - **minor** (0.1.0 → 0.2.0): fitur baru
   - **major** (0.1.0 → 1.0.0): perubahan besar
3. Workflow akan:
   - gagal kalau `[Unreleased]` di CHANGELOG kosong (tidak ada yang dirilis);
   - menaikkan `MARKETING_VERSION` dan `CURRENT_PROJECT_VERSION` di `project.yml`;
   - mengganti `## [Unreleased]` di CHANGELOG dan WHATS_NEW menjadi `## [x.y.z] - tanggal`
     (WHATS_NEW yang kosong diisi "Perbaikan kecil dan peningkatan di balik layar.");
   - build Release universal (arm64 + x86_64) dengan signing ad-hoc, lalu memverifikasi signature dan versi;
   - push commit `Rilis vX.Y.Z` dan tag `vX.Y.Z` ke `main`;
   - membuat GitHub Release berisi `Pomopet-x.y.z.zip`, file `.sha256`, dan catatan dari WHATS_NEW + CHANGELOG.

Kalau build gagal, belum ada yang di-push, jadi aman diulang.

> **Proteksi branch:** workflow ini push langsung ke `main` memakai `GITHUB_TOKEN`. Kalau `main`
> diberi ruleset/branch protection yang mewajibkan PR, tambahkan **GitHub Actions** ke daftar bypass.
> Kalau tidak, langkah push akan ditolak.

## Pasang / update di Mac

```bash
bash scripts/install-latest.sh
```

Script ini mengunduh rilis terbaru, mencocokkan sha256, menutup app lama, memasang ke `/Applications`,
menghapus atribut quarantine, lalu membuka app. Data di `~/Library/Application Support/Pomopet` tidak tersentuh.

App tidak dinotarisasi (tidak ada akun Apple Developer). Kalau dipasang manual dari zip, saat pertama dibuka pilih
**System Settings → Privacy & Security → Open Anyway**. Karena signature ad-hoc berbeda di setiap build,
izin notifikasi mungkin diminta ulang setelah update.
