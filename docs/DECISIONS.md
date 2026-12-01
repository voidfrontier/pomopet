# Keputusan tambahan (di luar BRIEF.md)

Disepakati 2026-12-01.

## Timer
1. Pause tidak mengakhiri sesi. Satu sesi = start sampai stop/selesai; durasi = menit aktif. Batas 5 menit berlaku untuk total itu.
2. Mac sleep / layar terkunci saat fokus → timer otomatis pause; waktu sleep tidak dihitung.
3. Fokus selesai → istirahat mulai otomatis; fokus berikutnya mulai manual.
4. Task yang ditempel ditandai selesai → timer tetap jalan, menit tetap tercatat ke task itu.

## Todo
5. "Tertunda N hari" dihitung sejak task masuk Hari ini; reset kalau dipindah ke Nanti.
6. Task selesai tampil dicoret sampai batas hari (04:00), lalu disembunyikan (tetap di DB).
7. Task cukup judul; bisa edit, hapus, urut ulang (drag).
8. Statistik v1: menit fokus hari ini + total di panel. Halaman statistik menyusul.

## Pet
9. Ukuran 64×64 pt (sprite 32×32 di-scale 2×).
10. Posisi disimpan per layar (UUID display). Layar hilang → pindah ke layar utama, kembali saat layar dicolok lagi.
11. Panel menempel di samping pet; tutup dengan klik di luar / Esc. Gerakan < 3 px = klik.
12. Launch at login: toggle di Settings (langkah 6).

## Teknis
13. User di macOS 15+, di mana ScreenCaptureKit mengabaikan `sharingType = .none`. Flag tetap dipasang, tapi andalan utama adalah shortcut ⌥⌘P; Settings memberi catatan bahwa fitur ini tidak dijamin.
14. Cadangan notifikasi: suara + animasi pet, kalau izin notifikasi bermasalah karena signing lokal.

## UI panel (langkah 2)
- Panel 300×440: timer di atas, tab segmented "Hari ini (n)" / "Nanti (n)", field tambah task, list.
- Task: centang di kiri, tombol pindah list di kanan, double-click untuk ubah, klik kanan untuk Ubah/Pindah/Hapus, drag untuk urut ulang.
- Task baru dan task yang dipindah masuk ke urutan paling bawah.

## Pet (langkah 5)
- Prioritas mood: senang (2,5 detik setelah task dicentang / naik tahap) > fokus (timer jalan, tidak dijeda) > tidur (istirahat) > murung (ada task Hari ini tertunda > 3 hari) > idle.
- Fokus yang dijeda dihitung idle.
- Naik tahap memunculkan notifikasi + animasi senang. Tahap tertinggi yang pernah dicapai disimpan, jadi tidak pernah mundur.

## Sprite (langkah 7)
- Sprite dibuat secara prosedural oleh `tools/generate_sprites.py` (bisa diganti gambar tangan dengan format yang sama).
- 3 tahap × 5 mood, masing-masing 4 frame 32×32, dirender 2× dengan `interpolation(.none)`.

## Fitur lanjutan (2026-12-01)
- Sisa waktu: badge di bawah pet + countdown di menu bar, masing-masing bisa dimatikan. Badge hanya muncul saat timer berjalan.
- Istirahat panjang: default 15 menit setiap 4 sesi tercatat (≥ 5 menit, termasuk yang di-stop). Reset setelah istirahat panjang dan saat ganti hari.
- Evolusi dipercepat (menggantikan angka di BRIEF): bayi 50 menit, remaja 750 menit.
- DND lewat app Shortcuts (macOS tidak punya API publik), toggle default mati, dimatikan saat fokus selesai/stop/pause.
- Interaksi: dielus, jalan-jalan di pinggir layar, menegur + auto-pause saat idle, reaksi klik 3×.

## Istirahat (2026-12-01)
- Setelah fokus selesai, istirahat menunggu konfirmasi (fase `breakReady`), default aktif.
- Peringatan default: banner persisten di tengah atas layar; opsi layar penuh (Lewati aktif setelah 10 detik).
- Kalau masih ada input saat istirahat / menunggu konfirmasi: tegur paling sering sekali per menit (suara menegur, pet !, banner 5 detik).

## Obrolan naga (2026-12-01)
- Sumber kalimat: daftar bawaan `chatter.json` (offline). AI (Claude API) bisa jadi opsi nanti.
- Bahasa Indonesia santai, boleh campur Inggris. Nama default "Pomo", gaya polos-lucu, kadang sok tahu.
- Pertanyaan dengan tombol jawaban; jawaban diingat untuk followup.
- Frekuensi default 8–20 menit saat santai; diam saat fokus; satu kalimat di awal istirahat; komentar saat jalan-jalan; komentar kontekstual.
- Klik gelembung = tutup. Mengetik ~30 karakter/detik dengan blip (bisa dimatikan). Maks 100 karakter. Gaya pixel art, juga untuk pesan agent.
