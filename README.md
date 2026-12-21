<p align="center">
  <img src="docs/screenshots/hero-overview.png" alt="NotchSprout — Deep focus, right at the top of your screen" width="100%">
</p>

# NotchSprout

A native macOS notch focus timer, accountability coach, study workspace, and ambient companion built with **Swift 6** and **SwiftUI / AppKit**.

Everything lives right inside the MacBook notch — staying completely out of your way until you hover or need it.

---

## Screenshots

| Focus Timer & Study Music | Clean Break Guard |
| :---: | :---: |
| ![Focus Timer](docs/screenshots/focus-timer.png) | ![Clean Break Guard](docs/screenshots/break-guard.png) |

| Accountability Coach & Shield | Pure Recovery Tracker |
| :---: | :---: |
| ![Accountability Coach](docs/screenshots/accountability-coach.png) | ![Pure Recovery Tracker](docs/screenshots/pure-tracker.png) |

---

## Key Features

### Focus Timer & Notch Layouts
- **Multiple notch stages** — Switch between Compact Hub, Bento, Hardware Deck, Liquid Stage, and Retro Strip views (`NotchFocusCompactHubView`, `NotchFocusBentoView`, `NotchFocusHardwareDeckView`, `NotchFocusLiquidStageView`, `RetroNotchStripView`).
- **Liquid-water smart dodge** — Automatically melts back up into the notch and turns click-through when your cursor approaches browser or app tabs.
- **Session setup flow** — Multi-step pre-session picker for Tag, Task, Music & Mood, plus split-flap animations, session-complete overlays, and confetti celebrations.
- **Menu bar companion** — Lightweight `LSUIElement` app with a custom monochrome apothecary jar status item (`Start/Pause`, `Reset`, `Snap to Notch`, `Tasks & Study Forest`, `Show/Hide`).

### Accountability Coach & Focus Blocker
- **Active browser tab awareness** — Checks active tabs in Safari, Google Chrome (including Beta/Canary), and Arc via AppleScript to detect distractions during focus sessions.
- **Gentle nudges & auto-pause** — Amber focus-check banner with one-click return to study, automatic timer pausing on drift, and optional full-screen Focus Shield overlay.
- **Smart media pausing** — Dual-layer idempotent pause for HTML5 video/audio in browsers and system media playback.
- **YouTube oEmbed metadata** — Fetches video titles/authors via YouTube's public oEmbed endpoint to distinguish study videos from distractions.

### Smart Breaks & Deep Rest
- **Guided break modes** — Memory Lock-In quiet replay checklists, Move & Eyes rest tray, Flow Grace tray, and Warm Return transitions (`SmartBreakSystem`).
- **Deep Rest & breathing** — Physiological sigh orb, Breathing Lotus animation, and full-screen sanctuary veil (`DeepRestBreathingEngine`).

### Tasks, Study Forest, Notes & Clipboard Portal
- **Tasks & Study Forest** — Built-in task portal, pixel tree study forest, subject/tag reports, and weekly/daily focus analytics (`StudyStore`, `StudyForestView`, `StudyTagReportEngine`, `NotchInNotchAnalyticsView`).
- **Quick Notes & Shelf** — Rich-text (`RTFD`) notes editor, clipboard portal, floating screenshot cards, and winged screenshot flight overlays (`NotchQuickNotesView`, `NotchPortalView`).
- **Local-only storage** — All sessions, tasks, notes, and preferences stay locally on your Mac. **No cloud or Google Sheets sync.**

### Ambient Audio, ASMR & Visual Companions
- **Built-in audio engine** — Supports local Music & ASMR stems (`Resources/Music/`, `Resources/ASMR/`), 8D spatial audio mode, mechanical typing sound profiles, and chime effects (`FocusAudioEngine`, `ChristianHymnEngine`).
- **Animated companions & dioramas** — Living notch environment, pixel buddy / jar mascot, ocean water & sunrise horizon views, plus optional Christian Faith and Classic Retro notch scenes (`LivingNotchWorld`, `ChristianFaithScenes`, `ChristianNotchDioramas`, `DavidGoliathNotchView`).

### Pure Recovery Tracker (Optional Tab)
- **Local streak & reflection tools** — Matchstick streak card with Metal volumetric fire, manual urge/reflection log wizard, 7-day trend analytics, and an offline evidence-based coping playbook (`PureRecoveryStore`, `PureEvidencePlaybook`, `PureMatchstickStreakCard`).

---

## Project Structure

```text
NotchSprout/
├── Package.swift                 # Swift 6.0 manifest (macOS 14+)
├── build_app.sh                  # Release build, .app bundler & ad-hoc signer
├── docs/screenshots/             # README screenshots
├── Resources/
│   ├── AppIcon.icns              # Application icon
│   └── pure_1000_playbook.json   # Offline coping playbook
└── Sources/NotchSprout/          # 45 SwiftUI / AppKit source files
```

---

## Requirements & Build

- **macOS 14.0+**
- **Swift 6.0** / Xcode Command Line Tools

```bash
./build_app.sh
open NotchSprout.app
```

> **Note:** On first use of browser focus checks, macOS will prompt for **Automation** permission (`NSAppleEventsUsageDescription`) for Safari, Chrome, or Arc.

---

## Privacy, Security & Known Notes

- **No secrets or tracking:** Zero API keys, tokens, emails, or personal paths exist in this repository.
- **No external sync:** Google Sheets synchronization is intentionally excluded from this repository.
- **Local assets excluded:** Large/copyrighted MP3 audio stems (`Resources/Music/`, `Resources/ASMR/`) and personal prompt files (`Resources/pure_2000_urge_questions.json`) are excluded via `.gitignore`.
- **Implementation notes for contributors:**
  - `FocusAccountabilityCoach` uses Apple's private `MediaRemote.framework` via `dlopen` for universal media pausing (works for local distribution; not Mac App Store compatible).
  - Browser AppleScript calls in `FocusBlockerManager.runOsascript` and `FocusAccountabilityCoach.runCoachOsascript` use `waitUntilExit()` without a timeout (adding a semaphore timeout like `FocusAccountabilityCoach.swift:1359` prevents hanging if a browser stops responding).
