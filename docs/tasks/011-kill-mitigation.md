# 011 Kill Mitigation

Status: done
Owner chat: Codex
Area: Core

## Goal

Reduce likely memory-pressure kills by removing local ASR, stopping cloud speech on background, limiting logs, and downsampling image-heavy UI.

## Scope

- Remove local sherpa-onnx ASR source, target references, bundled models, and third-party runtime files.
- Keep only iFlytek cloud speech recognition in Home and Settings.
- Stop cloud speech recognition and release pending chat attachments when the app enters background or inactive state.
- Compress selected chat and diary images before storing pending or persisted data.
- Generate thumbnails for chat and diary images.
- Render chat and diary list/calendar images from thumbnails, while image detail keeps the full-size compressed original.
- Keep only the most recent two request/response pairs in call logs.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

Result: passed on 2026-06-09.
