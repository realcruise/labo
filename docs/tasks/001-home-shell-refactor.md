# 001 Home Shell Refactor

Status: done
Owner chat: Codex
Area: Home

## Goal

Split the current home screen into focused SwiftUI views when feature behavior starts, without changing the visual result.

## Allowed Files

- `Labo/HomeView.swift`
- New Swift files under `Labo/` if they are added to `Labo.xcodeproj`
- `Labo.xcodeproj/project.pbxproj` only if new Swift files are added
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Avoid Editing

- Asset files unless a refactor requires renaming a referenced asset.
- Feature behavior outside the home shell.

## Requirements

- Preserve the current visual home screen.
- Keep `HomeView` as the public root view used by `LaboApp`.
- Extract only stable pieces, such as background, top bar, recommendation chips, input bar, and bottom tabs.
- Do not introduce routing or persistence in this task.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Completed 2026-06-22.
- Extracted stable home UI components without changing behavior:
  - `Labo/HomeTopBar.swift`
  - `Labo/HomeWelcomePrompt.swift`
  - `Labo/HomePlaceholderContent.swift`
  - `Labo/Core/UI/KeyboardDismissal.swift`
- `HomeView.swift` still owns state, SwiftData queries, chat orchestration, speech flow, and daily focus generation. Further reduction should happen with a dedicated state/view-model boundary rather than moving private state through many bindings.
- Verified with:
  - `xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build`
  - `xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'platform=iOS Simulator,name=iPhone 17' test`
