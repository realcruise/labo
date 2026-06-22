# 009 iFlytek Speech Input

Status: done
Owner chat: Codex
Area: Chat

## Goal

Turn the home chat input into a press-and-hold voice input by recording microphone audio, sending it directly to iFlytek real-time ASR, and submitting recognized text through the existing chat flow.

## Allowed Files

- `Labo/HomeView.swift`
- `Labo/Core/Speech/XFYunSpeechRecognizer.swift`
- `Labo.xcodeproj/project.pbxproj`
- `docs/TASKS.md`
- `docs/PROJECT_STATE.md`
- `docs/tasks/009-volc-speech-input.md`

## Avoid Editing

- SwiftData model schema unless persistence changes are explicitly required.
- Existing chat intent and LLM response behavior.

## Requirements

- Replace the chat text field with a centered `长按说话` press-and-hold control.
- Keep the chat upload button and remove the chat-side voice and send buttons.
- Start recording on press down and stop recording on release.
- Trigger a light haptic response when recording starts.
- Show an animated `识别中` state while recording or waiting for recognition.
- Use iFlytek signed WebSocket query parameters with AppID, APIKey, APISecret, UTC timestamp, UUID, and HMAC-SHA1 signature.
- Add a settings-page connectivity test for iFlytek WebSocket authentication without recording audio.
- Capture 16 kHz, 16-bit, mono PCM and send binary audio chunks.
- Submit recognized speech through the existing chat-send behavior without changing downstream message handling.
- Keep Todo text input behavior intact.
- Store speech settings locally through `@AppStorage`.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'platform=iOS Simulator,name=iPhone 17' -derivedDataPath DerivedData build
```

## Handoff Notes

- Implemented direct ASR client in `Labo/Core/Speech/XFYunSpeechRecognizer.swift`.
- Added microphone permission usage text through generated Info.plist build settings.
- Settings now collect iFlytek AppID, APIKey, APISecret, WebSocket endpoint, and language.
- Settings includes a `验证讯飞语音接入` button that opens a signed WebSocket and waits for the server handshake response.
- Verified with the command above. Simulator build passed.
- Runtime ASR requires real iFlytek credentials and microphone access on a device or simulator with audio input.
