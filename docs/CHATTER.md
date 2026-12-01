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
| `questions` | Pertanyaan dengan 2–3 pilihan jawaban; `reply` ditampilkan setelah dipilih |
| `followups` | Muncul kalau jawaban yang tersimpan cocok dengan `requires` |
| `walk` | Saat naga jalan-jalan |
| `breakStart` | Awal istirahat |
| `context.*` | Sesuai keadaan: `lateNight` (23:00–04:00), `morning` (05:00–11:00, sekali sehari), `manyMinutes` (≥ 100 menit fokus hari ini), `overdue` (task tertunda ≥ 3 hari), `emptyToday`, `nearGrowth` (≤ 30 menit lagi naik tahap) |

## Placeholder

`{name}` nama naga · `{time}` jam sekarang · `{minutes}` menit fokus hari ini ·
`{task}` task yang paling lama tertunda · `{days}` berapa hari tertunda · `{left}` menit menuju tahap berikutnya

## Aturan

- Maksimal 100 karakter per kalimat (setelah placeholder diisi).
- Label pilihan maksimal 18 karakter.
- Fun fact harus benar. Kalau ragu, jangan dimasukkan.

## Perilaku

- Diam saat fokus dan saat menunggu konfirmasi istirahat.
- Frekuensi obrolan acak: Jarang 20–40 menit, Normal 8–20 menit (default), Cerewet 3–8 menit, Mati.
- Kalimat yang baru dipakai (40 terakhir) tidak diulang dulu.
- Jawaban pertanyaan disimpan di UserDefaults (`chatter.answers`); hapus lewat Pengaturan → Lupakan jawabanku.
- Pesan dari agent coding punya prioritas lebih tinggi dan tidak tertimpa obrolan.
