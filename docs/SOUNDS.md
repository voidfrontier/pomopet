# Efek suara

File di `Pomopet/Resources/Sounds/` ikut di-bundle ke app. Nama file = event (`SoundEvent` di
`Pomopet/Sound/SoundPlayer.swift`). Format yang didukung: mp3, m4a, wav, aiff, caf.

Sumber: [myinstants.com](https://www.myinstants.com) (kategori Sound effects), dipilih pemilik repo.
Hak cipta tiap klip ada pada pemiliknya masing-masing; file ini dipakai untuk app pribadi.

| Event | File | Sumber |
|---|---|---|
| Fokus mulai | `focus-start.mp3` | Reload Gun Sound — `/media/sounds/reload-gun-sound_CpHCnmK.mp3` |
| Fokus selesai | `focus-done.mp3` | Anime Wow — `/media/sounds/anime-wow-sound-effect.mp3` |
| Istirahat mulai | `break-start.mp3` | formula 1 box box — `/media/sounds/formula-1-box-box.mp3` |
| Istirahat selesai | `break-done.mp3` | Samsung Bass Boosted Alarm — `/media/sounds/samsung-bass-boosted-alarm.mp3` |
| Task dicentang | `task-done.mp3` | ding sound effect — `/media/sounds/ding-sound-effect_2.mp3` |
| Naik tahap | `stage-up.mp3` | Among Us role reveal sound — `/media/sounds/among-us-role-reveal-sound.mp3` |
| Dielus | `petted.mp3` | BRUH sound effect — `/media/sounds/bruh-sound-effect_WstdzdM.mp3` |
| Klik 3× (bersin) | `sneeze.mp3` | Vine Boom (meme) — `/media/sounds/vine-boom-meme_cCCpxZG.mp3` |
| Menegur (tidak aktif) | `nudge.mp3` | metal gear alert sound effect — `/media/sounds/metal-gear-alert-sound-effect_XKoHReZ.mp3` |

Fokus selesai dan istirahat mulai diputar berurutan (jeda 1,6 detik). Setiap suara dipotong
setelah 4 detik. Pengguna bisa mengganti suara per event di Pengaturan → Suara; file kustom
disimpan di `~/Library/Application Support/Pomopet/Sounds/` dan diutamakan dari file bawaan.
Kalau tidak ada file sama sekali, dipakai suara sistem macOS.
