<p align="center"><img src="./Anti/Assets.xcassets/AppIcon.appiconset/anti-icon-1024.png" alt="ANTI MUSIC app icon" width="112" /></p>

<h1 align="center">ANTI MUSIC</h1>

<p align="center"><strong>Your music, beautifully — on iPhone, iPad, Apple Watch, Android, and Windows.</strong></p>

<p align="center">An open-source music player for Navidrome and OpenSubsonic servers featuring living artwork, synchronized lyrics, lossless playback, and a sleek dark interface.</p>

---

## Platforms

| Platform | Location | Stack | Status |
| :--- | :--- | :--- | :--- |
| **iOS / iPadOS / watchOS** | `Anti/`, `AntiWatch/`, `AntiWidgets/`, `Anti.xcodeproj` | SwiftUI, Metal, AVFoundation | Rebranded MPL-2.0 fork of Luma Music (requires macOS + Xcode to compile) |
| **Android** | `anti_music_app/` | Flutter (Dart) + `audioplayers` | Cross-platform app + APK build |
| **Windows** | `anti_music_app/` | Flutter (Dart) + Windows Media Foundation | Cross-platform app + GitHub Actions CI Windows EXE build |

---

## Android & Windows App Features (`anti_music_app/`)

- **Local Music mode (no server required):** Pick `.mp3`, `.flac`, `.m4a`, `.wav`, `.aac`, `.ogg`, `.opus`, or `.wma` files (and entire folders on Windows) directly from your device. Optional sibling `.lrc` files and LRCLIB lookup provide synced lyrics automatically.
- **Official YouTube Embed tab:** Paste any YouTube or YouTube Music link to save and play it via YouTube's official IFrame embed player (in-app on Android, browser embed launch on Windows).
- **Adaptive layout:** Left sidebar navigation + bottom desktop player dock with volume slider on **Windows**, bottom navigation bar + floating glass mini-player on **Android**.
- **Living artwork backdrop:** Smoothly drifting radial gradient canvas derived from each album's palette, with a **Reduce Motion** toggle.
- **Synchronized lyrics:** Local `.lrc` sidecars, OpenSubsonic structured lyrics, classic Subsonic LRC lyrics, and optional **LRCLIB** fallback with tap-to-seek, auto-scrolling, and word-by-word highlight.
- **Optional Navidrome / OpenSubsonic API support:** Salted MD5 auth (`t` + `s`), Home (`Newest`, `Rediscover`, `Quick Picks`), Library (`Albums`, `Artists`, `Playlists`, `Favorites`), live `search3`, streaming quality selector, and lossless format badges (`FLAC 24-bit/96kHz`).
- **Demo Library built in:** Launch and preview the full UI, playback controls, queue, and timed lyrics immediately.

### Build Locally

```bash
cd anti_music_app
flutter pub get
flutter analyze
flutter test

# Android APK
flutter build apk --release

# Windows EXE (run on Windows with Visual Studio C++ Desktop workload)
flutter build windows --release
```

Prebuilt **Android APK** and **Windows x64 ZIP** artifacts are also configured in [`.github/workflows/build-cross-platform.yml`](.github/workflows/build-cross-platform.yml).

---

## iOS / iPadOS / watchOS App

The iOS, iPadOS, and watchOS source is a rebranded fork of **Luma Music** (originally developed from **Cassette** by Mathieu Dubart).

- Open `Anti.xcodeproj` in **Xcode** on macOS.
- Replace the `PRODUCT_BUNDLE_IDENTIFIER` values with your own Apple Developer team prefix before signing for a device.
- All original MPL-2.0 copyright notices and provenance files are preserved.

---

## License & Attribution

**ANTI MUSIC** is licensed under the **Mozilla Public License 2.0 (MPL-2.0)**.

- Originally forked from [Luma Music](https://github.com/GimGyumin/Luma-Music) (Copyright © 2026 Kyumin), which was developed from [Cassette](https://github.com/MathieuDubart/cassette) (Copyright © 2024–2026 Mathieu Dubart).
- Files rewritten from Cassette keep their MPL-2.0 headers and are listed in [MPL-COVERED-FILES.md](MPL-COVERED-FILES.md).
- See [LICENSE](LICENSE), [NOTICE](NOTICE), [COPYRIGHT](COPYRIGHT), [IMPLEMENTATION-PROVENANCE.md](IMPLEMENTATION-PROVENANCE.md), and [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

<p align="center"><sub>ANTI MUSIC is an independent open-source project. It is not affiliated with or endorsed by Apple.</sub></p>
