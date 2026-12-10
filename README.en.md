<p align="center">
  <img src="Resources/icon-1024.png" width="128" height="128" alt="ADBroom icon">
</p>

<h1 align="center">ADBroom</h1>

<p align="center">
  Manage your <b>Android TV</b> from your Mac: remote, screen, apps and a safe debloater.
</p>

<p align="center">
  <a href="https://github.com/tahsingibi/adbroom/releases/latest"><img src="https://img.shields.io/github/v/release/tahsingibi/adbroom?label=release&color=1ea86b" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-111?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-universal-111" alt="Universal">
  <img src="https://img.shields.io/badge/SwiftUI-native-F05138?logo=swift&logoColor=white" alt="SwiftUI">
</p>

<p align="center">
  <a href="https://github.com/tahsingibi/adbroom/releases/latest"><b>Download (DMG)</b></a>
  &nbsp;·&nbsp; <a href="https://adbroom.sungur.dev">Website</a>
  &nbsp;·&nbsp; <a href="https://github.com/tahsingibi/adbroom-launcher">TV Launcher</a>
  &nbsp;·&nbsp; <a href="README.md">Türkçe</a> · <b>English</b>
</p>

---

## Features
- **Remote:** the app itself is a single-piece remote; D-pad ring, volume, channels, Input, media, power, keyboard shortcuts on your Mac and typing straight into the TV. Everything else slides out in a panel beside it
- **Screen:** watch the TV with picture and sound via scrcpy, quality presets, PNG screenshots
- **Apps:** install APKs and split APKs, search by name or package, open/stop apps, choose the default home screen
- **Safe debloat:** only disables packages (`pm disable-user`), never uninstalls; critical packages are detected live from the TV and locked, and everything comes back in one click
- **Launcher editor:** install/update [ADBroom Launcher](https://github.com/tahsingibi/adbroom-launcher); order, favorites, collections, appearance and modules, JSON backups
- **System:** RAM, storage, cache cleanup, reboot, TV animation speed
- **Updates:** daily check against GitHub; every downloaded package is verified with SHA-256
- English and Turkish interface

## Install
1. Download the DMG from the [latest release](https://github.com/tahsingibi/adbroom/releases/latest) and drag ADBroom to Applications.
2. If macOS says it can't be opened on first launch: System Settings › Privacy & Security › **Open Anyway**
   (ADBroom isn't notarized; you only need to do this once).
3. Install the TV tools:
   ```sh
   brew install android-platform-tools scrcpy
   ```

**Once on the TV:**
- Settings › Device Preferences › About › press **Build** 7 times
- Developer options › turn on **USB debugging** (network / wireless debugging on some TVs)
- Keep the Mac and TV on the same network. Tap the display at the top of the remote, type the TV's IP, press **Connect** and approve the prompt on the TV.
- If the TV asks for a pairing code (Android 11+), pair first with the link button, then connect to the IP:port the TV shows.

## Launcher
ADBroom Launcher is a separate product with its own repository, releases and APK:
**[tahsingibi/adbroom-launcher](https://github.com/tahsingibi/adbroom-launcher)**. It works without the Mac app.

The **Launcher** key at the bottom of the remote downloads the APK from GitHub, verifies its SHA-256 and installs it over ADB. Edit it,
then apply with **Save to TV**. Without a TV, **General › About › Download launcher APK** saves the file.

<details>
<summary><b>Remote shortcuts</b></summary>

| | |
|---|---|
| ← ↑ → ↓ | navigate |
| Enter | OK |
| ⌫ | back |
| H | home |
| Space | play / pause |
| = / − | volume |
| ] / [ | channel |
| M | mute |
</details>

<details>
<summary><b>What it can't do</b></summary>

- Antenna, HDMI and DRM content show as black when viewing.
- Viewing can stutter on weak TVs; pick Low quality. Audio needs Android 11+.
- Waking from deep sleep depends on the TV's Wake-on-LAN support.
- Some factory services restart even when disabled; they can't be stopped without root.
- Default home, HDMI and media support depend on the TV maker's APIs.
</details>

## Development
```sh
./build.sh                         # build/ADBroom.app (universal)
./build.sh --dmg                   # also dist/ADBroom-<version>.dmg and .sha256
swift scripts/make-icon.swift Resources/icon-1024.png   # regenerate the icon
```

Xcode or the Command Line Tools are enough. A failed build keeps the previous verified app.

Tests:
```sh
mkdir -p build/.module-cache
swiftc -swift-version 5 -module-cache-path build/.module-cache Sources/L10n.swift Sources/UpdateClient.swift \
  Sources/UpdateModel.swift Sources/LauncherDownload.swift Tests/UpdatesTests.swift -o build/updates-tests
build/updates-tests          # --live: check against GitHub
```

| Folder | Contents |
|---|---|
| `Sources` | SwiftUI app, ADB transport, launcher bridge |
| `Resources` | app icon |
| `Tests` | update/download and launcher protocol tests |
| `scripts` | icon generator, release scripts |
| `site` | adbroom.sungur.dev landing page (static, no build) |
| `docs` | [release guide](docs/RELEASING.md) |

**Releasing:** update `VERSION`, `BUILD_NUMBER` and `CHANGELOG.md`, push `main`, then run
`./scripts/release.sh` (draft) or `./scripts/release.sh --publish`. The script uploads `ADBroom-<version>.dmg`, its checksum
and a fixed-name `ADBroom.dmg` copy. The site's download buttons find the latest release on GitHub by themselves; a new
release needs no site change.

## License and notes
- [MIT](LICENSE). Screen viewing uses [scrcpy](https://github.com/Genymobile/scrcpy).
- The TV clean-up workflow builds on [Mert Çobanov's guide](https://tv.cobanov.dev/).
- ADBroom is not affiliated with Google, Android or any TV manufacturer. Android and Android TV are trademarks of Google LLC.

Made by [Tahsin Sungur](https://sungur.dev). If it helps you, you can [buy me a coffee](https://buymeacoffee.com/tahsingibi).
