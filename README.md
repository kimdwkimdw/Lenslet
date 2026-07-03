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
- Xcode command line tools or Xcode with SwiftPM support.
- Camera permission for Lenslet on first launch.

## Build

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
