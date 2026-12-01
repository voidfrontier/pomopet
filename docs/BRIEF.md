# Brief: Dragon Pomodoro, app todo dengan pixel pet untuk macOS

## Konteks
App pribadi untuk MacBook saya sendiri. Tidak didistribusikan dan tidak memakai akun Apple Developer berbayar, jadi build dan run langsung dari Xcode dengan signing lokal. Akibatnya, tidak ada iCloud, push notification, maupun App Store.

**Penting untuk sesi cloud:** environment cloud berjalan di Linux dan tidak bisa compile atau menjalankan app macOS. Tulis kodenya di repo, lalu saya yang build dan test di Xcode, kemudian melaporkan error atau hasilnya. Karena itu:
- Gunakan **XcodeGen** (`project.yml`) supaya file project berupa teks dan bisa ditulis tanpa Xcode. Jangan commit `.xcodeproj` yang dibuat manual.
- Tulis kode yang hati-hati. Setiap langkah harus kecil dan bisa diverifikasi oleh saya.
- Sertakan instruksi singkat cara build dan test di setiap langkah.

## Stack
- Swift + SwiftUI, dengan AppKit untuk jendela floating (`NSPanel`)
- Target macOS 14+
- SQLite via **GRDB.swift** (SPM)
- Shortcut global via **KeyboardShortcuts** (sindresorhus, SPM)
- Notifikasi lokal via `UserNotifications`
- Tanpa ikon Dock (`LSUIElement = YES`). Opsional: ikon di menu bar untuk Quit/Settings.

## Fitur yang sudah diputuskan

### Todo
- Dua list: **Hari ini** dan **Nanti** (backlog tanpa tanggal). Tidak ada kalender atau penjadwalan ke tanggal tertentu.
- Task bisa dipindah dari Nanti ke Hari ini dan sebaliknya.
- **Carry over:** task yang belum selesai otomatis pindah ke hari berikutnya dan menampilkan penanda "tertunda N hari".
- **Hari berganti jam 04:00** (bisa diatur di Settings), bukan tengah malam.

### Timer (pomodoro)
- Timer bebas: satu klik langsung start. Opsional, bisa ditempelkan ke task.
- Durasi fokus dan istirahat bisa diatur (default 25/5).
- Notifikasi lokal saat sesi fokus atau istirahat selesai.
- **Yang dihitung adalah menit fokus**, bukan jumlah sesi. Kalau di-pause atau di-stop, menit yang sudah berjalan tetap dihitung. **Sesi di bawah 5 menit diabaikan** (anti-farming).
- Simpan riwayat sesi (mulai, durasi, task_id opsional) untuk statistik dan pertumbuhan pet.

### Pet: naga mini pixel art
- Jendela floating, **selalu di atas semua app**, termasuk di atas app fullscreen.
- Bisa digeser bebas, posisinya diingat, dan menempel ke pinggir layar kalau didekatkan.
- **Shortcut global** untuk menyembunyikan/memunculkan pet (default ⌥⌘P, bisa diubah).
- **Tidak ikut terekam saat share screen atau screen recording** (`window.sharingType = .none`). Perlu dicek apakah masih efektif di versi macOS saya, karena kabarnya ScreenCaptureKit di macOS baru bisa mengabaikannya.
- **Klik pet** membuka panel kecil: timer di atas, list task di bawah.
- **State animasi:** idle (tanpa timer), fokus (timer jalan), istirahat/tidur, senang (sebentar saat task selesai), murung (ada task tertunda lebih dari 3 hari).
- **Tumbuh:** telur, lalu bayi saat total 250 menit fokus, lalu remaja saat 3.750 menit. **Tidak pernah mundur**, karena hukuman cukup lewat state murung.
- Sprite: **mulai pakai placeholder** (bentuk atau emoji sederhana). Sprite naga asli (3 wujud × 5 state) menyusul. Animasi berupa frame sprite sheet, dirender dengan `interpolation(.none)` supaya tetap tajam.

## Rencana pengerjaan (satu langkah per sesi kerja)
1. Setup XcodeGen dan jendela `NSPanel` floating dengan pet placeholder yang bisa digeser dan diingat posisinya. Pakai level floating, `collectionBehavior` `.canJoinAllSpaces` + `.fullScreenAuxiliary`, dan non-activating.
2. Panel yang muncul saat pet diklik, plus model data dan SQLite (GRDB) untuk task dengan list Hari ini dan Nanti.
3. Timer, notifikasi, dan pencatatan sesi.
4. Carry over, batas hari 04:00, dan penanda tertunda.
5. State pet dan sistem tumbuh.
6. Shortcut global, sembunyi dari screen capture, dan halaman Settings.
7. Sprite naga asli.

## Cara kerja yang saya mau
- Jawab singkat dan straight forward, dalam bahasa Indonesia.
- Satu langkah per giliran. Tunggu saya test di Xcode sebelum lanjut.
- Kalau ada keputusan desain baru yang belum tercakup di brief ini, tanya dulu dengan opsi dan rekomendasi.

**Mulai dari langkah 1.**
