# 004 Todo Inbox

Status: done
Owner chat: current
Area: Todo

## Goal

Create the first todo tab screen so the feature can be used independently as a lightweight personal Inbox.

## Allowed Files

- `Labo/HomeView.swift`
- New Swift files under `Labo/` if they are added to `Labo.xcodeproj`
- `Labo.xcodeproj/project.pbxproj` only if new Swift files are added
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Avoid Editing

- Chat message flow.
- Journal and Stats features.
- Storage or networking.

## Requirements

- Screen should be visually simple and fit the existing Labo style.
- Support local create, read, update, delete, and completion behavior.
- Support at most two task levels: top-level tasks and one level of subtasks.
- Keep the Todo page as a direct list with one empty editable row when no tasks exist.
- Keep the experience personal, quiet, and low-noise.
- Do not implement persistence in this task.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Implemented in `Labo/HomeView.swift`.
- Todo state is local SwiftUI memory state; tasks reset on app restart.
- The current Todo UI intentionally omits page title, search, and empty-state copy.
- Verified with the listed `xcodebuild` command.
