# 006 Stats Placeholder

Status: todo
Owner chat: unassigned
Area: Stats

## Goal

Create the first stats tab placeholder screen so analytics work can proceed independently.

## Allowed Files

- `Labo/HomeView.swift`
- New Swift files under `Labo/` if they are added to `Labo.xcodeproj`
- `Labo.xcodeproj/project.pbxproj` only if new Swift files are added
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Avoid Editing

- Chat message flow.
- Todo and Journal features.
- Storage or networking.

## Requirements

- Screen should be visually simple and fit the existing Labo style.
- Include enough structure to later add summary cards or charts.
- Do not add chart dependencies in this task.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Not started.
