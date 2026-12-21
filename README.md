# NotchSprout

A native macOS notch focus timer, accountability coach, study tracker, and ambient companion built with Swift 6 and SwiftUI.

## Requirements
- macOS 14.0+
- Swift 6.0 / Xcode Command Line Tools

## Features
- **Notch Focus Timer** — Compact notch pill and expanded deck/bento/liquid stage views with presets, smart breaks, and session completion overlays.
- **Focus Accountability Coach & Blocker** — Active tab awareness for Safari, Chrome, and Arc (via AppleScript) with distraction nudges and optional blocking overlays.
- **Ambient Audio & Hymns** — Built-in audio engine supporting local Music/ASMR stems placed under `Resources/Music/` and `Resources/ASMR/`.
- **Tasks, Quick Notes & Analytics** — In-notch task portal, quick notes, study forest, and progress analytics.
- **Google Sheets Sync (Optional)** — Two-way sync via `GoogleAppsScript_Sync.gs` (see security note inside the script before deploying).

## Project Structure
- `Package.swift` — Swift Package Manager manifest (`macOS 14+`, Swift 6)
- `Sources/NotchSprout/` — Native SwiftUI & AppKit application source code
- `Resources/` — App icon and `pure_1000_playbook.json` (large audio files and personal prompt banks are excluded via `.gitignore`)
- `build_app.sh` — Builds the release binary, packages `NotchSprout.app`, and ad-hoc signs it
- `GoogleAppsScript_Sync.gs` — Optional Google Apps Script for two-way sheet sync
- `LaunchVideo/` — Video rendering and audio-muxing scripts (rendered outputs and captures are gitignored)

## Build & Run
```bash
./build_app.sh
open NotchSprout.app
```

## Privacy & Local Assets
- No API keys or secrets are stored in this repository.
- Personal prompt banks (`Resources/pure_2000_urge_questions.json`) and large/copyrighted MP3 audio files are intentionally excluded from Git via `.gitignore` while remaining intact locally on disk.
- Before deploying `GoogleAppsScript_Sync.gs`, keep your Web App URL private and avoid exposing personal sheets with unauthenticated public access.
