# Contributing to NotchSprout

Thank you for your interest in contributing to NotchSprout.

## Project Architecture

All application code lives under `Sources/NotchSprout/`, organized by domain:

- `App/` — Entry point (`@main`), floating `NSPanel` window controller, and central `TimerViewModel`.
- `Features/Focus/` — Timer views, notch stages, accountability coach, blocker, smart breaks, and breathing tools.
- `Features/Study/` — Study store, task portal, forest view, tagging, and analytics.
- `Features/Portal/` — Quick notes (`RTFD`), clipboard portal, edge companion, and screenshot flight overlays.
- `Features/PureRecovery/` — Local recovery tracker, coping playbook, manual log wizard, and Metal streak card.
- `Audio/` — Ambient audio engine, hymn synthesis, and haptic tick engine.
- `Visuals/` — Living notch world, pixel buddy, retro scenes, ocean/sunrise views, and overlays.
- `Faith/` — Optional scripture library and faith-themed notch dioramas.

## Development Workflow

1. **Requirements:** macOS 14.0+, Swift 6.0 / Xcode Command Line Tools.
2. **Build & Run:**
   ```bash
   swift build
   ./build_app.sh
   open NotchSprout.app
   ```
3. **Before Opening a PR:**
   - Keep changes focused inside the matching module directory.
   - Do **not** commit personal paths (`/Users/...`), emails, API keys, `.mp3` stems, or `.app` build outputs.
   - Ensure `swift build` passes cleanly with no new errors.
   - Do **not** re-introduce cloud/Google Sheets sync or unauthenticated external webhooks.
