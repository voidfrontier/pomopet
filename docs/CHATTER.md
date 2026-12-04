# Obrolan naga

Semua kalimat ada di [`Pomopet/Resources/chatter.json`](../Pomopet/Resources/chatter.json). Edit file itu
untuk menambah atau mengubah obrolan, lalu jalankan:

```bash
python3 tools/check_chatter.py
```

CI (workflow **Content**) menjalankan cek yang sama di setiap PR yang mengubah file ini.

## Bagian

| Kunci | Kapan dipakai |
|---|---|
| `greetings` | Saat app dibuka |
| `facts`, `jokes` | Obrolan acak saat santai, dan pembuka istirahat |
| `riddles` | Tebak-tebakan (`text` + `answer`): naga bertanya dengan awalan "Tebak-tebakan:", jawaban muncul setelah tombol **Apa ya?** / **Nyerah** diklik |
| `questions` | Pertanyaan dengan 2–3 pilihan jawaban; `reply` ditampilkan setelah dipilih |
| `followups` | Muncul kalau jawaban yang tersimpan cocok dengan `requires` |
| `walk` | Saat naga jalan-jalan |
| `breakStart` | Awal istirahat |
| `context.*` | Sesuai keadaan: `lateNight` (23:00–04:00), `morning` (05:00–11:00, sekali sehari), `manyMinutes` (≥ 100 menit fokus hari ini), `overdue` (task tertunda ≥ 3 hari), `emptyToday` (list Hari ini kosong), `allDone` (semua task Hari ini selesai), `nearGrowth` (≤ 30 menit lagi naik tahap), `streak` (≥ 3 hari berturut-turut ada sesi fokus, termasuk hari ini), `streakAtRisk` (streak ≥ 2 hari tapi hari ini belum fokus, 16:00–23:00), `longSession` (sesi ≥ 45 menit baru selesai; sekali per sesi, juga bisa jadi pembuka istirahat), `weekend` (Sabtu/Minggu, sekali sehari) |

## Placeholder

`{name}` nama naga · `{time}` jam sekarang · `{minutes}` menit fokus hari ini ·
`{task}` task yang paling lama tertunda · `{days}` berapa hari tertunda · `{left}` menit menuju tahap berikutnya ·
`{streak}` jumlah hari streak fokus · `{session}` panjang sesi fokus terakhir (menit)

## Aturan

- Maksimal 100 karakter per kalimat (setelah placeholder diisi; untuk tebak-tebakan termasuk awalan "Tebak-tebakan: ").
- Label pilihan maksimal 18 karakter.
- Fun fact harus benar. Kalau ragu, jangan dimasukkan.

## Perilaku

- Diam saat fokus dan saat menunggu konfirmasi istirahat.
- Frekuensi obrolan acak: Jarang 20–40 menit, Normal 8–20 menit (default), Cerewet 3–8 menit, Mati.
- Kalimat yang baru dipakai (40 terakhir) tidak diulang dulu.
- Jawaban pertanyaan disimpan di UserDefaults (`chatter.answers`); hapus lewat Pengaturan → Lupakan jawabanku.
- Pesan dari agent coding punya prioritas lebih tinggi dan tidak tertimpa obrolan.
