# Labo Project State

Last updated: 2026-06-22

## Current Goal

Build Labo, an iOS AI assistant app. The current app is a native SwiftUI implementation of the home screen based on the H5/Figma reference files under `refer/`.

## Current App State

- Xcode project: `Labo.xcodeproj`
- Scheme: `Labo`
- Bundle id: `com.labo.app`
- Minimum iOS target: iOS 17.0
- Main app entry: `Labo/LaboApp.swift`
- Current main screen: `Labo/HomeView.swift`
- WeChat Mini Program entry: `miniprogram/app.json`
- Home shell components:
  - top bar: `Labo/HomeTopBar.swift`
  - welcome/recommendation prompt: `Labo/HomeWelcomePrompt.swift`
  - simple placeholder content: `Labo/HomePlaceholderContent.swift`
- Local model definitions: `Labo/Core/Models/LocalModels.swift`
- App settings boundary: `Labo/App/AppSettings.swift`
- AI client boundary: `Labo/Core/AI/AIClient.swift`
- AI intent classification boundary: `Labo/Core/AI/AIIntentClassifier.swift`
- Chat business flow boundary: `Labo/Features/Chat/ChatService.swift`
- Chat UI components:
  - shared chat models/input/bubbles: `Labo/Features/Chat/ChatViews.swift`
  - camera picker: `Labo/Features/Chat/CameraImagePicker.swift`
  - web reference extraction and web view: `Labo/Features/Chat/ChatReferences.swift`
  - history sidebar: `Labo/Features/Chat/HistorySidebar.swift`
- Todo business rules boundary: `Labo/Features/Todo/TodoService.swift`
- Todo UI components:
  - inbox screen: `Labo/Features/Todo/TodoInboxView.swift`
  - editor sheet: `Labo/Features/Todo/TodoEditorView.swift`
  - row component: `Labo/Features/Todo/TodoRow.swift`
  - support types and parsing helpers: `Labo/Features/Todo/TodoSupport.swift`
- Journal UI components:
  - storage helpers: `Labo/Features/Journal/DiaryStore.swift`
  - feature shell: `Labo/Features/Journal/DiaryFeatureView.swift`
  - list screen: `Labo/Features/Journal/DiaryListView.swift`
  - calendar screen: `Labo/Features/Journal/DiaryCalendarView.swift`
  - editor sheet: `Labo/Features/Journal/DiaryEditorView.swift`
  - image components: `Labo/Features/Journal/DiaryImageViews.swift`
- Settings UI components:
  - settings overview and business actions: `Labo/Features/Settings/SettingsViews.swift`
  - shared setting rows/fields: `Labo/Features/Settings/SettingsControls.swift`
  - prompt editor sheet: `Labo/Features/Settings/PromptEditorView.swift`
  - call log viewer: `Labo/Features/Settings/CallLogTextView.swift`
- Chat attachment storage boundary: `Labo/Core/Storage/ChatAttachmentStore.swift`
- Shared chat date formatting: `Labo/Core/Formatting/ChatDateFormatters.swift`
- Shared UI utilities: `Labo/Core/UI/SharedUI.swift`
- Speech recognition client: `Labo/Core/Speech/XFYunSpeechRecognizer.swift`
- Home UI now includes a local chat message flow.
- Todo tab now opens a lightweight local Inbox backed by SwiftData.
- App data is now explicitly local-first; the future backend boundary is a self-hosted AI Gateway, not remote business data storage.

## Implemented

- Native SwiftUI app scaffold.
- Native WeChat Mini Program scaffold under `miniprogram/` with chat, todo, journal, stats, settings, local storage, and OpenAI-compatible chat completion boundary.
- Home screen with:
  - top bar with left menu glyph, title, and tappable avatar settings entry
  - left menu glyph opening a history conversation drawer
  - plain white full-screen background
  - greeting copy and recommendation chips shown only before the first user message of the natural day
  - bottom input bar
  - bottom tab buttons for chat, todo, journal, stats
- Chat flow with:
  - persisted local `ChatConversation` and `ChatMessage` records through SwiftData
  - one conversation group per natural day
  - user and AI message bubbles
  - chat input defaults to voice mode, supports tap-to-edit text input, 0.5-second press-and-hold voice input, and recognized speech is submitted through the existing chat send flow
  - chat input hint/status text can be toggled in Settings and appears above the press-and-hold input control
  - local PhotosPicker image selection from the `+` button
  - pending selected image preview above the input before send, using compressed image data and thumbnail previews
  - chat image persistence in the app Documents `ChatImages` directory with generated thumbnails for list rendering
  - `Attachment` records linked to user chat messages
  - full-screen-covering history drawer grouped by date, showing date and user-message turn count
  - tapping a history date shows that day's chat records in the main chat area
  - follow-up questions sent while viewing a history date are persisted into today's conversation, temporarily shown in the viewed date, and visible when returning to today's chat
  - a separate DeepSeek Flash intent-classification call before handling each sent message
  - ordinary chat replies call the configured OpenAI-compatible chat completions endpoint when `intent=chat`
  - Todo creation from model output only when the LLM returns `intent=create_todo`, confidence is at least `0.7`, and `todo.title` is non-empty
  - local Todo-intent fallback for obvious phrases such as “提醒我”, “待办”, and “加入待办” when the model is missing, fails, or does not return a confident Todo result
  - chat-only speech input that records 16 kHz PCM and uses iFlytek real-time ASR over WebSocket, then submits recognized text through the existing chat flow
  - cloud speech recognition is cancelled when the app enters background or inactive state
  - one chat send remains in-flight until the AI/Todo reply finishes; users cannot send another chat message while waiting for the current reply
  - chat auto-scroll pauses after the user drags the message list during an in-progress reply, so streaming content does not interrupt manual browsing
  - streamed chat replies are batched into short natural updates before refreshing SwiftUI, reducing stutter from token-by-token UI updates
- Bottom tab icons use SVG assets from `/Users/cruise/Downloads/figma icon/`.
- `HomeBackground.imageset` still exists as an unused asset from an earlier visual iteration.
- Bottom input and tab area are anchored with `safeAreaInset(edge: .bottom)`; the history drawer overlay is applied after that inset so it can cover the input and tabs.
- Bottom system home indicator is hidden through `.persistentSystemOverlays(.hidden)`.
- Todo Inbox with:
  - local persisted task creation from the bottom input bar
  - local persisted task creation from structured LLM `todo` results in chat
  - local persisted task creation from chat fallback parsing for obvious Todo wording
  - optional structured description, due date, due time, priority, source, and source message fields
  - inline task title editing
  - inline task note editing as a second row
  - completion toggles
  - deletion
  - soft deletion through `deletedAt`, preserving completed/deleted tasks for future review
  - a default empty editable row when no tasks exist
  - one level of subtasks, keeping the maximum depth at two levels
  - no page title, search field, or empty-state copy
- Journal tab with:
  - local SwiftData `DiaryEntry` model using `id`, `title`, `content`, `images`, `date`, `createdAt`, and `updatedAt`
  - seeded mock entries on first launch
  - one-time migration from legacy UserDefaults diary metadata into SwiftData
  - Documents-directory image persistence for PhotosPicker selections with compressed images and generated thumbnails
  - month calendar with recorded-date markers, previous/next month controls, today state, selected date state, and date filtering
  - entry list cards with title, two-line summary, timestamp, optional first-image thumbnail, and delete menu
  - empty state with “写一篇”
  - create, detail, edit, and delete flows inside the journal feature
  - soft deletion through `deletedAt`, preserving entries for future review
  - optional images, up to 9 per entry, with thumbnail deletion
- SwiftData local model foundation with `TodoItem`, `DiaryEntry`, `ChatConversation`, `ChatMessage`, `Attachment`, and `ActivityEvent`.
- AI Gateway boundary in code with `AIClient`, `MockAIClient`, and `GatewayAIClient`; no real model API key or remote business data storage is added to the app.
- OpenAI-compatible chat completion remains a cloud/self-hosted HTTP model boundary. Local sherpa-onnx ASR has been removed from the app target and workspace to reduce memory pressure.
- Intent classification uses its own OpenAI-compatible DeepSeek Flash settings, defaulting to `https://api.deepseek.com` and `deepseek-v4-flash`, so ordinary chat model settings are not reused for routing.
- `AIIntentClassifier` owns the intent prompt, JSON parsing, and Todo confidence threshold.
- `ChatService` owns the chat send business flow: model intent classification, local Todo fallback, ordinary chat completion, pending reply finalization, and model error handling.
- `TodoService` owns Todo creation and soft deletion rules shared by Chat and Todo UI.
- Settings overview sheet from the top-right avatar button with local `UserDefaults` configuration for:
  - large language model provider, API key, model, optional Base URL, and call Prompt
  - separate DeepSeek Flash intent-classification model name, API Key, and Base URL
  - iFlytek speech recognition AppID, APIKey, APISecret, WebSocket endpoint, language, and a connectivity validation button
  - chat input hint/status visibility
  - reply language and local-first preference
  - permanent local chat history notice for review and retrospectives
  - a large language model access validation button that checks the configured `/v1/models` endpoint and reports success or failure inline

## Key Assets

- `Labo/Assets.xcassets/HomeBackground.imageset/home-background.png`: currently unused background asset.
- `Labo/Assets.xcassets/Avatar.imageset/avatar.png`: avatar copied from the H5 reference.
- `Labo/Assets.xcassets/button-chat.imageset/button-chat.svg`: chat tab icon.
- `Labo/Assets.xcassets/todo.imageset/todo.svg`: todo tab icon.
- `Labo/Assets.xcassets/journal.imageset/journal.svg`: journal tab icon.
- `Labo/Assets.xcassets/data.imageset/data.svg`: stats tab icon.

## Run And Verify

Build for the simulator:

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

Build for the currently used iPhone 17 simulator:

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'id=65E500E9-16FE-44B8-A474-E2433056008E' -derivedDataPath /tmp/LaboDerived build
```

Install and launch on that simulator:

```bash
xcrun simctl install 65E500E9-16FE-44B8-A474-E2433056008E /tmp/LaboDerived/Build/Products/Debug-iphonesimulator/Labo.app
xcrun simctl launch 65E500E9-16FE-44B8-A474-E2433056008E com.labo.app
```

Open the WeChat Mini Program:

```text
Import /Users/cruise/FunnyThings/Labo/miniprogram in WeChat DevTools.
```

Static-check Mini Program JavaScript and JSON:

```bash
find miniprogram -name '*.js' -print -exec node --check {} \;
find miniprogram -name '*.json' -print -exec node -e "JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'))" {} \;
```

## Open Decisions

- The bottom tab currently changes local selected state and swaps in simple feature content within `HomeView`; there is still no shared router.
- Chat input bar now sends text and an optional selected local image. Todo input bar still creates Todo records directly.
- The bottom input bar is shown only for Chat and Todo; Journal and Stats keep the tab bar without the input field.
- Todo and Journal now persist locally through SwiftData.
- Chat and Attachment SwiftData models are now used by the Home chat UI. ActivityEvent is still reserved for future activity logging, and Stats remains a placeholder.
- There is no remote business database, account system, CloudKit, APNs, or Apple developer capability dependency.
- `GatewayAIClient` defines the future self-hosted AI Gateway contract; Home chat now uses an OpenAI-compatible `/v1/chat/completions` client for intent classification and ordinary replies.
- Home chat displays only the model's `reply_text` by default; Settings can switch chat bubbles to show the raw model response for debugging. Structured fields such as `todo` are used by business logic.
- Chat history is permanently saved locally for review and retrospectives.
- The chat welcome prompt stays centered and is hidden after the first user message of the current natural day.
- The chat area can temporarily view a selected historical day; tapping the Chat tab returns the view to today.
- The chat view scrolls to the latest message when opened and when pending AI replies are replaced by final content, unless the user has manually dragged the message list during output.
- Settings values are collected locally with `@AppStorage`; key names and normalization are centralized in `AppSettings`. Validation can test the configured model endpoint, and chat sending now reads provider, API key, model, Base URL, call Prompt, and reply locale through `LLMSettings`. Speech recognition reads only iFlytek cloud settings for personal use; secrets are still not stored in Keychain.
- `HomeView.swift` remains the home shell and orchestration point. Stable pure UI pieces have been split into `HomeTopBar`, `HomeWelcomePrompt`, and `HomePlaceholderContent`; deeper splits should first introduce clearer state boundaries.
- Journal and Todo have been split by screen/component. Chat and Settings now also have smaller owned files for references, history, camera picker, shared controls, prompt editing, and call log viewing.
- The workspace has been initialized as a Git repository with a clean baseline commit. Local `DerivedData` and Xcode user-state files are excluded from the tracked project.
- Root-level Core files have been moved into owned folders: AI code under `Labo/Core/AI`, SwiftData models under `Labo/Core/Models`, and speech recognition under `Labo/Core/Speech`. Xcode groups now mirror the high-level `App/Core/Features` structure.

## Coordination Rule

Every feature chat must read these files before editing:

- `docs/PROJECT_STATE.md`
- `docs/CONVENTIONS.md`
- `docs/TASKS.md`
- the specific file in `docs/tasks/` assigned to that chat

Every feature chat must update its task file and this project state file before finishing.
