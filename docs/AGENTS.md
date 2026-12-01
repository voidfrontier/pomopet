# Integrasi agent coding

Naga Pomopet bisa tahu kapan agent coding di Mac kamu **bekerja**, **menunggu input**, **selesai**,
atau **error**. Integrasi memakai URL scheme `pomopet://`, jadi bisa dipanggil dari terminal,
hooks, atau app apa pun. Hanya agent yang berjalan **di Mac yang sama** yang bisa memicu naga.

## Perilaku

| Sinyal | Naga | Suara | Notifikasi |
|---|---|---|---|
| `working` | Badge ⚙️ berputar di pojok naga | — | — |
| `waiting` | Reaksi **!**, badge ✋ oranye, gelembung bicara | Agent menunggu | Ya, juga saat fokus |
| `done` | Senang + gelembung bicara | Agent selesai (bisu saat fokus) | Ya (tidak saat fokus) |
| `error` | Murung sebentar + gelembung bicara | Agent error | Ya |
| `idle` | Agent dihapus dari daftar | — | — |

- Banyak agent sekaligus dibedakan lewat `id`. Badge menampilkan yang paling butuh perhatian
  (menunggu > bekerja). Daftar agent aktif tampil di panel naga.
- Agent tanpa update selama 10 menit dianggap berhenti dan dihapus.
- Integrasi bisa dimatikan di Pengaturan → Integrasi agent coding.

## URL

```
pomopet://agent?state=working|waiting|idle|done|error&id=ID&name=NAMA&message=TEKS
pomopet://react?mood=happy|petted|sneeze|nudge|sad&message=TEKS
```

`message` tampil sebagai gelembung bicara (maks. 60 karakter, hilang setelah 6 detik).
Pakai `open -g` supaya Pomopet tidak ke depan:

```bash
open -g "pomopet://agent?state=done&name=build&message=Tests%20passed"
```

## Perintah `pomopet-agent`

Pasang lewat Pengaturan → Integrasi agent coding → **Pasang perintah pomopet-agent**
(disalin ke `~/.local/bin/pomopet-agent`). Perintah ini meng-encode URL dan selalu keluar
dengan kode 0, jadi tidak pernah menggagalkan agent.

```bash
~/.local/bin/pomopet-agent working --name "skrip deploy"
~/.local/bin/pomopet-agent done --name "skrip deploy" --message "Deploy selesai"
~/.local/bin/pomopet-agent react sneeze --message "Hai!"
```

Dengan `--claude`, perintah ini membaca JSON hook Claude Code dari stdin
(`session_id` → id, folder `cwd` → nama, `message` → gelembung).

## Claude Code

Tombol **Salin hooks Claude Code** di Pengaturan menyalin konfigurasi ini. Gabungkan ke
`~/.claude/settings.json` (semua project) atau `.claude/settings.json` (satu project):

```json
{
  "hooks": {
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent working --claude" }] }],
    "PreToolUse": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent working --claude" }] }],
    "Notification": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent waiting --claude" }] }],
    "Stop": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent done --claude" }] }],
    "SessionEnd": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent idle --claude" }] }]
  }
}
```

- `UserPromptSubmit` / `PreToolUse`: bekerja (setiap tool call juga memperbarui status, jadi
  sesi panjang tidak dianggap mati).
- `Notification`: Claude menunggu izin atau input.
- `Stop`: Claude selesai menjawab satu giliran.
- `SessionEnd`: sesi ditutup.

Kalau sudah punya `hooks` lain, tambahkan entri di atas ke array event yang sama.
Lihat [dokumentasi hooks Claude Code](https://code.claude.com/docs/en/hooks).

## Antigravity

Antigravity punya hooks di `.agents/hooks.json` (per workspace) atau `~/.gemini/config/hooks.json`
(global), dengan event `PreToolUse`, `PostToolUse`, dan `PreInvocation`
([dokumentasi](https://antigravity.google/docs/hooks)). Event "selesai" (`Stop`) belum terdokumentasi
resmi, dan beberapa laporan komunitas menyebut hooks belum selalu jalan di IDE, jadi **uji dulu di
versimu**. Contoh (format mengikuti hooks Claude Code / Gemini CLI, belum diverifikasi):

```json
{
  "hooks": {
    "PreInvocation": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent working --name antigravity --id antigravity" }] }],
    "PostToolUse": [{ "matcher": "*", "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent working --name antigravity --id antigravity" }] }],
    "Stop": [{ "hooks": [{ "type": "command", "command": "$HOME/.local/bin/pomopet-agent done --name antigravity --id antigravity" }] }]
  }
}
```

**Cadangan yang pasti jalan:** tambahkan rule untuk agent (Customizations → Rules), misalnya:

> Saat kamu selesai mengerjakan tugas, jalankan `~/.local/bin/pomopet-agent done --name antigravity --message "<ringkasan singkat>"`.
> Saat kamu butuh keputusan atau izin dari saya, jalankan `~/.local/bin/pomopet-agent waiting --name antigravity --message "<pertanyaan singkat>"` sebelum bertanya.

## Tes

Pengaturan → Integrasi agent coding → tombol **Bekerja / Menunggu / Selesai / Error**, atau:

```bash
open -g "pomopet://agent?state=waiting&name=tes&message=Halo"
```
