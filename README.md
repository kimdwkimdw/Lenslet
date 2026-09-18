![Lenslet header](Resources/README/header.png)

# Lenslet

Lenslet is a small personal macOS menu-bar camera utility. It opens a live camera popover from the status bar, captures JPEG photos, and opens the save folder.

Lenslet is inspired by [kibalabs/scopie](https://github.com/kibalabs/scopie), but is not a fork.

## Features

- Menu-bar only app, with no Dock icon.
- Live camera preview in a resizable popover.
- Floating controls for quit, capture, and open save folder.
- Mirror-mode preview by default, with captures saved to match the current mirror state.
- Double-click the resize handle to fit the popover width to the camera aspect ratio.
- Captures JPEG files to `~/Pictures/Lenslet`.
- Keeps high-quality photo capture while lowering preview frame rate when supported.

## Requirements

- macOS 13 or later.
- Camera permission for Lenslet on first launch.

## Install with Homebrew

```bash
brew tap kimdwkimdw/tap
brew trust --cask kimdwkimdw/tap/lenslet
brew install lenslet
open /Applications/Lenslet.app
```

Or use `brew install --cask kimdwkimdw/tap/lenslet` in one command.
The current release supports Apple Silicon Macs. It is ad-hoc signed and is not
notarized by Apple; if macOS blocks the first launch, review it in
**System Settings > Privacy & Security**.

Update with `brew upgrade --cask lenslet` and remove with
`brew uninstall --cask lenslet`. Your photos in `~/Pictures/Lenslet` are preserved.
The [Homebrew tap](https://github.com/kimdwkimdw/homebrew-tap) contains the cask and
release update instructions. This is a third-party tap, so the initial `brew tap`
and `brew trust` steps are required before using the short `brew install lenslet` command.

## Build

Building from source requires Xcode command line tools or Xcode with SwiftPM support.

```bash
swift test
scripts/build-app.sh
```

The app bundle is written to:

```text
.build/Lenslet.app
```

## Privacy

Lenslet is local-only. It does not include analytics, networking, cloud sync, or third-party SDKs. Camera access is used only for the live preview and photo capture. Captured photos are saved locally under `~/Pictures/Lenslet`.

Lenslet stores only small UI preferences, such as the last popover size, in macOS `UserDefaults`.

## License

Lenslet is released under the MIT License. See [LICENSE](LICENSE).

The app uses Apple platform frameworks (`AppKit`, `AVFoundation`) and Apple SF Symbols-derived interface icons for macOS UI. Do not reuse those icon assets outside Apple platform UI contexts without checking Apple's SF Symbols terms.
