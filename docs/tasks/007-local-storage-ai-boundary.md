# 007 Local Storage And AI Gateway Boundary

Status: done
Owner chat: Codex
Area: Core

## Goal

Move Labo toward a local-first architecture and define a thin self-hosted AI Gateway boundary without adding remote business data storage.

## Allowed Files

- `Labo/LaboApp.swift`
- `Labo/HomeView.swift`
- New Swift files under `Labo/`
- `Labo.xcodeproj/project.pbxproj`
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Requirements

- Keep diary, todo, chat, attachments, and stats data local.
- Add SwiftData as the local persistence foundation.
- Keep diary image files in the app Documents directory.
- Migrate old diary metadata from `UserDefaults` into SwiftData on first run.
- Move Todo from in-memory state to persisted local data.
- Add an AI client abstraction with mock and Gateway-backed implementations.
- Do not add CloudKit, APNs, account sync, or Apple developer capabilities.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Implemented `LocalModels.swift` with SwiftData models for todo, diary, chat, attachments, and activity events.
- Implemented `AIClient.swift` with `MockAIClient` and `GatewayAIClient`.
- `LaboApp` now installs a SwiftData model container.
- Todo data now persists locally via SwiftData.
- Journal data now comes from SwiftData; legacy `UserDefaults` diary metadata is imported once.
- Build passed on 2026-05-31 with the verification command above.
- Also installed and launched on booted iPhone 17 simulator (`65E500E9-16FE-44B8-A474-E2433056008E`); app launched without crashing.
