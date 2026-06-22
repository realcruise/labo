# 003 Tab Routing

Status: todo
Owner chat: unassigned
Area: Core

## Goal

Make bottom tabs route to separate feature areas while preserving the home chat tab as the default selected tab.

## Allowed Files

- `Labo/HomeView.swift`
- New Swift files under `Labo/` if they are added to `Labo.xcodeproj`
- `Labo.xcodeproj/project.pbxproj` only if new Swift files are added
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Avoid Editing

- Chat message behavior.
- Persistence, networking, or API layer.
- Existing asset names.

## Requirements

- Keep the bottom tab bar visual design.
- Show a distinct placeholder body for todo, journal, and stats tabs.
- Keep all tab state in one owner.
- Do not use UIKit tab bars unless there is a specific reason.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Not started.
