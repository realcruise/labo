# 005 Journal Module

Status: done
Owner chat: Codex
Area: Journal

## Goal

Create the first usable journal module so journal work can proceed independently.

## Allowed Files

- `Labo/HomeView.swift`
- New Swift files under `Labo/` if they are added to `Labo.xcodeproj`
- `Labo.xcodeproj/project.pbxproj` only if new Swift files are added
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Avoid Editing

- Chat message flow.
- Todo and Stats features.
- Storage or networking.

## Requirements

- Screen is visually simple and fits the existing Labo style.
- Includes a month calendar that marks dates with entries and filters by selected date.
- Supports local create, read, update, and delete flows.
- Supports optional images via PhotosPicker, stored under the app Documents directory.
- Persists entries with UserDefaults using the requested `DiaryEntry` shape.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Implemented in `Labo/HomeView.swift` to avoid changing Xcode project file wiring while the app shell is still compact.
- Build passed on 2026-05-30 with the verification command above.
