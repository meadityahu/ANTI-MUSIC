<p align="center"><img src="./assets/anti-music-logo.png" alt="ANTI MUSIC app icon" width="112" /></p>

<h1 align="center">ANTI MUSIC</h1>

<p align="center"><strong>Play your local music, YouTube embeds, and self-hosted libraries in one dark, minimal player.</strong></p>

<p align="center">Open-source music player with ready-to-install <strong>Android</strong> and <strong>Windows</strong> builds (no server required), plus a source-only <strong>iOS / iPadOS / watchOS</strong> edition for Navidrome, OpenSubsonic, and Jellyfin servers. Featuring animated artwork backdrops, synchronized lyrics (<code>.lrc</code> &amp; LRCLIB), and lossless format support.</p>

<p align="center">
  <a href="https://github.com/meadityahu/ANTI-MUSIC/releases/tag/v1.1.0"><strong>Download v1.1.0</strong></a>
  &nbsp;&nbsp;·&nbsp;&nbsp;
  <a href="https://github.com/meadityahu/ANTI-MUSIC/releases/download/v1.1.0/ANTI-MUSIC-v1.1.0-android.apk">Android APK</a>
  &nbsp;&nbsp;·&nbsp;&nbsp;
  <a href="https://github.com/meadityahu/ANTI-MUSIC/releases/download/v1.1.0/ANTI-MUSIC-v1.1.0-windows-x64.zip">Windows x64 ZIP</a>
</p>

---

## Platforms

| Platform | Location | Stack | What's Supported |
| :--- | :--- | :--- | :--- |
| **Android** | `anti_music_app/` | Flutter (Dart) + `audioplayers` + `webview_flutter` | Local audio, in-app official YouTube Embeds, Demo Library, optional Navidrome/OpenSubsonic · **APK on Releases** |
| **Windows** | `anti_music_app/` | Flutter (Dart) + Windows Media Foundation | Local files/folders, YouTube Embed browser launch, Demo Library, optional Navidrome/OpenSubsonic · **x64 ZIP on Releases** |
| **iOS / iPadOS / watchOS** | `Anti/`, `AntiWatch/`, `AntiWidgets/`, `Anti.xcodeproj` | SwiftUI, Metal, AVFoundation | Navidrome, OpenSubsonic & Jellyfin client (MPL-2.0 fork of Luma Music · **source only, requires macOS + Xcode**) |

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
