# Changelog

Semua perubahan penting (teknis) dicatat di sini. Hal yang perlu diketahui pengguna ditulis di [WHATS_NEW.md](WHATS_NEW.md).

Format mengikuti [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/). Nomor versi mengikuti `MARKETING_VERSION` di `project.yml`.

## [Unreleased]

## [2.0.1] - 2026-12-04

### Added
- Tebak-tebakan di obrolan naga: bagian `riddles` di `chatter.json` (18 tebakan), jawaban muncul setelah tombol **Apa ya?** / **Nyerah**. Validator ikut mengecek `riddles`.
- 11 dad jokes baru di `jokes`.
- Isi obrolan naga bertambah dari 137 jadi 240 (sekarang 269 dengan tebak-tebakan) kalimat/pertanyaan: sapaan, fun fact, lelucon, komentar jalan-jalan dan awal istirahat, 10 pertanyaan baru dan 13 followup.
- Komentar kontekstual baru: `streak`, `streakAtRisk`, `longSession`, `allDone`, `weekend`, dengan placeholder `{streak}` dan `{session}`. `FocusLog` kini menghitung `streakDays` dan mengingat sesi terakhir.

### Fixed
- `emptyToday` ("list masih kosong") tidak lagi muncul saat semua task Hari ini sudah selesai; sekarang diganti `allDone`.

## [2.0.0] - 2026-12-01

### Added
- Gelembung bicara bergaya pixel art dengan animasi mengetik (~30 karakter/detik) dan bunyi "blip" orisinal (`blip.wav`, dari `tools/generate_blip.py`). Gelembung mengikuti naga saat jalan atau digeser, dan bisa diklik untuk menutup (`BubbleCenter`, `BubbleController`, `PixelBubbleView`).
- Obrolan naga (`ChatterEngine`): pertanyaan random dengan tombol jawaban (jawaban diingat dan dipakai lagi), fun fact, lelucon, komentar saat jalan-jalan dan awal istirahat, serta komentar kontekstual (larut malam, pagi, menit fokus, task tertunda, list kosong, hampir tumbuh). Diam saat fokus.
- `Pomopet/Resources/chatter.json` (137 kalimat/pertanyaan), validator `tools/check_chatter.py`, workflow CI **Content**, panduan `docs/CHATTER.md`.
- Pengaturan → Obrolan naga: nama naga (default "Pomo"), frekuensi (Mati/Jarang/Normal/Cerewet), suara ketik, Ngobrol sekarang, Lupakan jawabanku.

### Changed
- Gelembung pesan agent memakai gaya pixel dan animasi mengetik yang sama, dengan prioritas di atas obrolan; batas pesan agent naik ke 80 karakter.

### Added
- Integrasi agent coding lewat URL scheme `pomopet://` (`AgentHub`):
  - `pomopet://agent?state=working|waiting|idle|done|error&id=&name=&message=`, dan `pomopet://react?mood=…` untuk reaksi bebas.
  - Badge status agent di pojok naga (⚙️ bekerja / ✋ menunggu), daftar agent aktif di panel, gelembung bicara untuk `message`.
  - Reaksi: menunggu → ! + suara + notifikasi (juga saat fokus); selesai → senang (suara & notifikasi tidak muncul saat fokus); error → murung + notifikasi. Agent tanpa update 10 menit dihapus.
- Perintah `pomopet-agent` (di-bundle, dipasang ke `~/.local/bin` dari Pengaturan), termasuk mode `--claude` untuk hooks Claude Code.
- Pengaturan → Integrasi agent coding: toggle, pasang perintah, salin hooks Claude Code, tombol tes.
- Suara `agent-done`/`agent-waiting`/`agent-error` (memakai suara fokus selesai/menegur, bisa diganti).
- `docs/AGENTS.md`: panduan Claude Code dan Antigravity.
- CI Build mengecek isi app: `pomopet-agent.sh`, suara, sprite, dan URL scheme `pomopet`.

### Added
- Fase baru `breakReady`: setelah fokus selesai, istirahat menunggu konfirmasi "Mulai istirahat" (bisa dimatikan). Pet menampilkan tanda !, badge berwarna pink, ikon menu bar 🔔.
- `BreakOverlayController`: peringatan istirahat berupa banner di tengah atas layar yang tetap tampil sampai dikonfirmasi/dilewati, atau mode layar penuh di semua layar (tombol Lewati aktif setelah 10 detik).
- Teguran saat istirahat: kalau masih ada input keyboard/mouse, paling sering sekali per menit muncul suara + reaksi pet + banner singkat (`TimerEngine.breakNag`). Bisa dimatikan.
- Pengaturan: konfirmasi istirahat, gaya peringatan (banner/layar penuh), teguran saat istirahat.

### Fixed
- Notifikasi "Fokus selesai" ditunda 2 detik saat DND otomatis aktif, supaya tidak tertelan DND yang belum sempat dimatikan.

## [1.0.0] - 2026-12-01

### Added
- Efek suara per event (`SoundPlayer`, `SoundEvent`): fokus mulai/selesai, istirahat mulai/selesai, task dicentang, naik tahap, dielus, klik 3×, dan menegur. Fokus selesai dan istirahat mulai diputar berurutan.
- 9 klip suara dari myinstants di `Pomopet/Resources/Sounds/`, daftar sumbernya di `docs/SOUNDS.md`.
- Pengaturan → Suara: toggle, volume, tombol coba per event, ganti dengan file sendiri (disalin ke `~/Library/Application Support/Pomopet/Sounds/`), dan reset ke bawaan.
- Cadangan suara sistem macOS kalau file tidak ditemukan. Cooldown per event (mis. elusan beruntun) dan batas durasi 4 detik.

### Changed
- Notifikasi tidak memutar suara sendiri saat efek suara Pomopet aktif, supaya tidak dobel.

### Added
- Interaksi pet:
  - **Dielus**: kursor digerakkan bolak-balik di atas pet (4 kali ganti arah dalam 1,5 detik) memunculkan mood `petted` dengan hati.
  - **Jalan-jalan**: saat idle, setiap 90–240 detik pet berjalan 40–110 pt menyusuri pinggir layar lalu kembali (mood `walk`, sprite dicerminkan saat ke kiri). Batal saat diklik, digeser, disembunyikan, panel terbuka, atau mood berubah. Bisa dimatikan.
  - **Menegur + auto-pause**: kalau tidak ada input keyboard/mouse selama N menit (default 5) saat fokus, timer dijeda di titik terakhir kamu aktif (menit idle tidak dihitung), muncul notifikasi, dan pet memakai mood `nudge` (tanda !) sampai fokus dilanjutkan. Bisa dimatikan.
  - **Klik 3×**: pet berputar lalu bersin api (mood `sneeze`); panel kembali ke keadaan sebelum klik pertama.
- Sprite baru `petted`, `walk`, `nudge`, `sneeze` untuk ketiga tahap (generator diperluas, kaki bisa diangkat saat jalan).
- Pengaturan "Interaksi pet".

### Changed
- Reaksi sesaat (senang, dielus, bersin) memakai satu mekanisme dengan prioritas. Animasi mulai dari frame pertama setiap kali mood berganti.

### Added
- Do Not Disturb otomatis saat fokus (opsional, default mati): Pomopet menjalankan dua shortcut buatan pengguna lewat `/usr/bin/shortcuts` (`FocusModeController`). DND menyala saat fokus berjalan dan mati saat selesai/stop/jeda atau toggle dimatikan.
- Pengaturan DND: nama shortcut, tombol Periksa / Tes mulai / Tes selesai / Buka Shortcuts, panduan membuat shortcut.
- Indikator "Do Not Disturb aktif" di panel timer.

### Changed
- Jendela Pengaturan bertinggi tetap (640 pt) dan bisa di-scroll.

### Added
- Sisa waktu timer di bawah pet (badge) dan di menu bar (ikon + countdown), masing-masing bisa dimatikan di Pengaturan.
- Istirahat panjang: default 15 menit setiap 4 sesi tercatat, keduanya bisa diatur. Hitungan sesi di-reset setelah istirahat panjang dan saat ganti hari, dan ditampilkan di panel ("sesi n/4").

### Changed
- Ambang evolusi dipercepat: bayi di 50 menit fokus (sebelumnya 250), remaja di 750 menit (sebelumnya 3.750).
- Pet yang sudah melewati ambang baru naik tahap saat app dibuka, dengan notifikasi dan animasi senang.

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
