# Pomopet

App todo + pomodoro dengan naga mini pixel art untuk macOS 14+. Pemakaian pribadi.

- Brief: [docs/BRIEF.md](docs/BRIEF.md)
- Keputusan tambahan: [docs/DECISIONS.md](docs/DECISIONS.md)

## Build

Project Xcode di-generate dari `project.yml` (XcodeGen) dan tidak di-commit.

```bash
brew install xcodegen
```

```bash
xcodegen generate
```

```bash
open Pomopet.xcodeproj
```

Di Xcode: scheme **Pomopet**, destination **My Mac**, lalu ⌘R.
Jalankan `xcodegen generate` lagi setiap ada file baru atau `project.yml` berubah.

Signing memakai "Sign to Run Locally" (tanpa akun Developer).
