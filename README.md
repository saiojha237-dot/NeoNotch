# NeoNotch — Dynamic Island & Lock Screen Companion for Mac

A lightweight, native **SwiftUI + AppKit** macOS app built specifically for **notchless MacBooks** — **MacBook Neo** (13" Liquid Retina, 2408×1506) and **MacBook Air M1** (13.3" Retina, 2560×1600) — while also auto-adapting to **notched MacBook Air M2+ and MacBook Pro** displays when you connect or switch Macs.

---

## Features

- **Adaptive Notch Pill (Notchless + Notched)**
  - Auto-detects whether the active display has a physical camera housing via `NSScreen.safeAreaInsets.top` and `auxiliaryTopLeftArea` / `auxiliaryTopRightArea`.
  - On **MacBook Neo** and **MacBook Air M1**, draws a sleek floating **Dynamic Island pill** (either *Inside Menu Bar* or *Below Menu Bar* so menu items are never obscured).
  - Click-through when collapsed so your cursor still reaches menu bar items around or beneath it.
  - Multi-monitor & follow-cursor aware.
- **Music Controls (Apple Music & Spotify)**
  - Live track title, artist, album, playback progress scrubber, play/pause, previous/next, and Spotify album artwork.
  - Animated mini equalizer bars in the collapsed pill while music is playing.
- **Quick Notes**
  - Create, delete, copy, and **pin** a note directly to StandBy & the Lock Screen saver.
- **Alarms & Focus Timers (Pomodoro)**
  - Recurring weekday/weekend/one-shot alarms with snooze (5 min) and dismiss banner.
  - Time-sensitive macOS notifications (`UNUserNotificationCenter`) so alarm alerts show up even while your Mac is locked.
  - Quick `5m`, `15m`, and `25m` countdown timers that display live inside the collapsed notch pill.
- **System Controls & Telemetry**
  - Output volume slider & mute toggle, Dark/Light mode toggle, live MacBook battery % & charging badge (via `IOKit.ps`), Screen Saver trigger, Lock Mac shortcut, and Sound/Display Settings shortcuts.
- **Lock Screen & StandBy Support (macOS-safe)**
  - macOS does **not** allow third-party apps to draw arbitrary interactive overlays directly over the secure `loginwindow` Lock Screen. NeoNotch gives you the three officially supported alternatives:
    1. **StandBy Lock Display (`⌃⌥L`)** — full-screen interactive ambient dashboard with giant clock, live music controls, next alarm/timer, battery badge, and pinned note (plus a 1-click System Lock button).
    2. **Companion `NeoNotchSaver.saver` Screen Saver** — reads `~/Library/Application Support/NeoNotch/shared_state.json` every second so your live clock, song, alarm/timer, battery, and pinned note appear when the screen saver/lock display activates.
    3. **Time-Sensitive Notifications** — alarm & timer completion banners appear on the real macOS Lock Screen.

---

## Keyboard Shortcuts

| Shortcut | Action |
| --- | --- |
| `⌃⌥N` (Control + Option + N) | Toggle Notch expand / collapse |
| `⌃⌥L` (Control + Option + L) | Toggle StandBy Lock Display |
| `Esc` | Exit StandBy Lock Display |
| `⌃⌘Q` (Control + Command + Q) | System Lock Mac |

Global hotkeys use Carbon `RegisterEventHotKey`, so **no Accessibility permission is required**.

---

## Project Structure

```text
NeoNotch/
├── Package.swift                 # SwiftPM manifest (macOS 14+, zero dependencies)
├── project.yml                   # XcodeGen spec for NeoNotch.app + NeoNotchSaver.saver
├── build.sh                      # One-command macOS build & .app packager
├── Config/
│   ├── Info.plist
│   ├── Saver-Info.plist
│   └── NeoNotch.entitlements
└── Sources/
    ├── NeoNotch/
    │   ├── NeoNotchApp.swift     # @main, NSStatusItem, hotkeys, lock observers
    │   ├── AppState.swift        # Central coordinator & shared state exporter
    │   ├── Models/
    │   │   └── AppModels.swift
    │   ├── Services/
    │   │   ├── PersistenceManager.swift
    │   │   ├── DisplayDetector.swift
    │   │   ├── MusicController.swift
    │   │   ├── AlarmTimerManager.swift
    │   │   ├── SystemController.swift
    │   │   └── HotKeyManager.swift
    │   ├── Window/
    │   │   ├── NotchWindowController.swift
    │   │   └── StandByWindowController.swift
    │   └── Views/
    │       ├── NotchRootView.swift
    │       ├── MusicTabView.swift
    │       ├── NotesTabView.swift
    │       ├── AlarmsTabView.swift
    │       ├── ControlsTabView.swift
    │       ├── SettingsTabView.swift
    │       └── StandByOverlayView.swift
    └── NeoNotchSaver/
        └── NeoNotchSaverView.swift  # Companion .saver Screen Saver bundle
```

---

## How to Build & Run on Your Mac (Neo or Air M1)

Copy the `NeoNotch/` folder to your Mac and run:

### Option A — Quick Build (`NeoNotch.app`, no XcodeGen needed)

Requires Xcode Command Line Tools (`xcode-select --install`) on macOS 14+.

```bash
cd NeoNotch
chmod +x build.sh
./build.sh
cp -R dist/NeoNotch.app /Applications/
open /Applications/NeoNotch.app
```

### Option B — Full Build with Companion Screen Saver (`NeoNotchSaver.saver`)

Requires full Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`):

```bash
cd NeoNotch
chmod +x build.sh
./build.sh
cp -R dist/NeoNotch.app /Applications/
open dist/NeoNotchSaver.saver   # Installs into System Settings → Screen Saver
open /Applications/NeoNotch.app
```

> **Note on macOS 26 (Tahoe) Screen Savers:** Some macOS 26 builds have known preview-sizing quirks for third-party `.saver` bundles in System Settings. Even if the preview thumbnail looks small, the full-screen saver and NeoNotch's built-in **StandBy Mode (`⌃⌥L`)** both work normally.

### Option C — Build a Drag-and-Drop `NeoNotch.dmg`

On macOS:

```bash
cd NeoNotch
chmod +x build.sh package_dmg.sh
./build.sh --dmg
open dist/NeoNotch.dmg
```

### Option D — Build `NeoNotch.dmg` Automatically in the Cloud (GitHub Actions)

If you don't want to install Xcode locally, push the `NeoNotch/` folder to a GitHub repository. The included workflow (`.github/workflows/build-dmg.yml`) runs on `macos-15`, compiles `NeoNotch.app` and `NeoNotchSaver.saver`, packages `dist/NeoNotch.dmg`, and uploads it as a downloadable artifact (`NeoNotch-macOS-DMG`) under the **Actions** tab.

---

## First-Launch Permissions

1. **Notifications** — Allow so alarms and timers surface on your Lock Screen.
2. **Automation** (prompted the first time you control Music, Spotify, or Dark Mode/Lock) — click **OK** in System Settings → Privacy & Security → Automation.
3. **Launch at Login** — Toggle inside **NeoNotch → Settings** once the app is copied to `/Applications/`.
