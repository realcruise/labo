# Labo Conventions

## Multi-Chat Workflow

Each chat should work from one task file under `docs/tasks/`.

Before editing:

1. Read `docs/PROJECT_STATE.md`.
2. Read `docs/CONVENTIONS.md`.
3. Read `docs/TASKS.md`.
4. Read the assigned `docs/tasks/*.md` file.
5. Check current files that the task may touch.

Before finishing:

1. Run the verification command listed in the task.
2. Update the task file status.
3. Update `docs/PROJECT_STATE.md` if behavior, structure, assets, or commands changed.
4. Summarize touched files and any unresolved risks.

## Ownership Boundaries

Use these intended module boundaries as the app grows:

- `Home`: home layout, input bar, recommendation chips, bottom tab shell.
- `Chat`: message list, conversation state, message sending, streaming UI.
- `Todo`: todo list, todo creation, completion state.
- `Journal`: journal entry list, editor, date grouping.
- `Stats`: charts, summaries, data visualizations.
- `Core`: shared models, storage, networking, theme, routing.

Current code is still compact and lives mostly in `Labo/HomeView.swift`. Do not split files just for tidiness. Split when a feature needs ownership separation.

## Edit Rules

- Keep changes scoped to the assigned task.
- Do not rewrite unrelated UI or assets.
- Do not move files referenced by `Labo.xcodeproj` unless the task explicitly requires it.
- If touching `project.pbxproj`, run a full build before finishing.
- Preserve existing asset names unless the task is specifically about asset cleanup.
- Prefer SwiftUI-native state and small value types.
- Keep shared dependencies explicit until there is a real need for an app-wide environment object.
- Avoid adding third-party packages without a specific task and approval.

## SwiftUI Rules

- Use `@State` for local UI state.
- Use `@Binding` when child views mutate parent-owned value state.
- Keep view code composable; extract subviews when the file becomes hard to edit safely.
- Keep layout responsive with `GeometryReader`, `safeAreaInset`, `scaledToFill`, `scaledToFit`, and stable frame constraints where appropriate.
- Verify safe area behavior on simulator when touching top or bottom layout.
- For images intended as backgrounds, use proportional scaling. Avoid stretch distortion.

## Visual Rules

- Home currently uses a plain white background. If a full-screen image background returns, it should reach the top edge and ignore safe area.
- Foreground controls should remain in normal safe area unless explicitly requested.
- Bottom input and tab area should sit above the iPhone bottom safe area.
- The iPhone home indicator should remain hidden on the current home screen.
- Bottom tab SVGs should render as template images so selected/unselected colors remain controlled in SwiftUI.

## Verification

Default build check:

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

When the iPhone 17 simulator is already used in the thread:

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'id=65E500E9-16FE-44B8-A474-E2433056008E' -derivedDataPath /tmp/LaboDerived build
```

Only skip verification if the task is docs-only.
