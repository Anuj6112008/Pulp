<div align="center">

# 🟣 Pulp

**A unified local and plugin-first streaming music player built with Flutter & Rust.**

<p align="center">
  <img src="https://img.shields.io/badge/Platform-Windows-0078D6?style=for-the-badge&logo=windows&logoColor=white">
  <img src="https://img.shields.io/badge/Platform-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white">
  <img src="https://img.shields.io/badge/Platform-Linux-FCC624?style=for-the-badge&logo=linux&logoColor=black">
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?style=for-the-badge&logo=flutter&logoColor=white">
  <img src="https://img.shields.io/badge/Rust-MSVC-orange?style=for-the-badge&logo=rust&logoColor=white">
  <img src="https://img.shields.io/badge/License-GPL--2.0-blue?style=for-the-badge">
</p>

**Pulp** is an open-source music player designed to give you absolute freedom over your audio.
Mix your **local device music** with an infinite universe of streams powered by a secure,
**Rust-backed plugin system**. No ads, no interruptions — just your tunes, your way. 🎵

</div>

---

## 🙏 Credits & Attribution

> **This project is a modified fork of [Bloomee](https://github.com/HemantKArya/BloomeeTunes)**
> created by **[HemantKArya](https://github.com/HemantKArya)**, licensed under the
> [GNU GPL-2.0](./LICENSE).
>
> Massive thanks to Hemant and all original Bloomee contributors for building the
> foundation this project stands on. The plugin engine, player core, lyrics system,
> and much of the architecture are their work. Pulp adds its own branding, UI
> direction, and feature set on top of it.
>
> If you enjoy this app, consider starring the original repository too! ⭐

---

## 🚀 Features

- [x] 🚫 **Ad-Free Experience:** Zero interruptions, just pure music.
- [x] 🦀 **Plugins system:** Secure, auto-updating `.bex` plugin system for endless music sources.
- [x] 📂 **Local Music:** Play your local offline music seamlessly alongside online streams.
- [x] 🎤 **Karaoke-Style Lyrics:** Time-synced lyrics with manual offset adjustment.
- [x] 🎛️ **Audio Equalizer:** Built-in Equalizer and customizable Crossfade transitions.
- [x] 🔄 **Smart Replace:** Auto-recovery finds working streams if a playlist track goes dead.
- [x] 📊 **Last.fm Scrobbling:** Automatically log your listening history (offline caching included).
- [x] 🎮 **Discord Rich Presence:** Show off your current tunes on your Discord profile.
- [x] 🌍 **Global Charts:** Daily updated charts from installed plugins.
- [x] 🖥️ **Cross-Platform:** Native media controls and shortcuts for Windows, Linux, and Android.
- [x] 💾 **Backup & Restore:** Export/import your library and settings via JSON or M3U.
- [x] 🤖 **Smart Recommendations:** Smarter song suggestions (Last.fm / plugin based).
- [x] 🆎 **Multi-Language Support:** Localized interface in 10 languages.

---

## 🌍 Language Support

| Language | Native Name | Status |
|----------|------------|--------|
| 🇮🇳 Hindi | हिन्दी | ✅ Complete |
| 🇺🇸 English | English | ✅ Complete |
| 🇰🇷 Korean | 한국어 | ✅ Complete |
| 🇩🇪 German | Deutsch | ✅ Complete |
| 🇪🇸 Spanish | Español | ✅ Complete |
| 🇯🇵 Japanese | 日本語 | ✅ Complete |
| 🇨🇳 Chinese | 中文 | ✅ Complete |
| 🇫🇷 French | Français | ✅ Complete |
| 🇵🇹 Portuguese | Português | ✅ Complete |
| 🇹🇷 Turkish | Türkçe | ✅ Complete |

---

## 🛠️ Building from Source

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable channel)
- [Rust toolchain](https://rustup.rs/) (`stable-msvc` on Windows)
- JDK 17 + Android SDK (for Android builds)
- Windows: enable **Developer Mode** (symlink support for plugins)

### Setup

```bash
git clone <this-repo>
cd <repo-folder>

flutter pub get

# Windows / Linux desktop
flutter build windows
flutter build linux

# Android
flutter build apk --split-per-abi
```

> **Note:** The Rust side lives in `rust/` and is compiled automatically during the
> build via `rust_builder` (flutter_rust_bridge / cargokit).

---

## 📁 Project Structure

```
lib/
├── blocs/          # BLoC / Cubit state management
├── core/           # theme, models, constants, DI
├── l10n/           # localization (10 languages)
├── plugins/        # .bex plugin engine (Rust-backed)
├── routes/         # go_router navigation
├── screens/        # UI screens & widgets
├── services/       # player, downloads, backup, scrobbling…
└── src/rust/       # generated flutter_rust_bridge bindings
rust/               # Rust core: plugins, downloads, parsing
```

---

## 🤝 Contributing

Contributions are welcome — bug reports, feature ideas, and PRs alike.

1. Open an Issue to discuss your idea.
2. Fork and create a feature branch.
3. Submit a Pull Request.

Please read [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

---

## 📄 License

Distributed under the **GNU General Public License v2.0** — see [LICENSE](./LICENSE).

```
Pulp — a modified fork of Bloomee (https://github.com/HemantKArya/BloomeeTunes)
Copyright (C) Hemant KArya and original Bloomee contributors
Additional modifications Copyright (C) Pulp contributors
Licensed under GPL-2.0
```

---

<p align="center"><i>Made with ❤️</i></p>
