# Task 008: Settings Overview

Status: done

## Goal

Make the navbar avatar button open a general settings page.

## Scope

- Add a settings presentation entry point from the home top-right avatar button.
- Support local configuration for large language model provider, API key, model, optional base URL, and call prompt.
- Support local configuration for speech recognition provider, API key, model, and language.
- Add a small set of app-level configuration toggles.
- Add a large language model access validation button with inline result state.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

Result: passed on 2026-05-31.
