# 002 Chat Message Flow

Status: done
Owner chat: Codex
Area: Chat

## Goal

Turn the home input into a basic local chat flow: user can type a message, submit it, and see it appear in a message list.

## Allowed Files

- `Labo/HomeView.swift`
- New Swift files under `Labo/` if they are added to `Labo.xcodeproj`
- `Labo.xcodeproj/project.pbxproj` only if new Swift files are added
- `docs/PROJECT_STATE.md`
- `docs/TASKS.md`

## Avoid Editing

- Todo, Journal, and Stats features.
- Networking or real AI API calls.
- Existing visual assets.

## Requirements

- Add a lightweight message model.
- Keep state local unless the work clearly needs shared app state.
- Preserve the bottom input layout and safe area behavior.
- Add an explicit send action. If no send icon is designed yet, use the existing right-side input button as the submit trigger.
- Tapping a welcome prompt recommendation should send that prompt into the chat using the normal chat flow.
- Empty input should not create a message.
- Support selecting one local image before sending a chat message.
- Persist chat messages, chat image attachments, and per-day conversation groups locally.
- Add the left-side history drawer with date and user-message turn count.
- Hide the welcome prompt after the first user send on the same natural day.
- Keep the welcome prompt centered while it is visible.
- When entering the chat view, position the conversation at the latest message.
- When an AI reply replaces the pending message content, automatically scroll the chat to the latest reply.
- Use the configured OpenAI-compatible LLM endpoint for ordinary chat replies.
- Use the configured LLM endpoint to classify intent before handling each chat message.
- Create Todo records only from structured LLM `todo` data when `intent=create_todo`, confidence is at least `0.7`, and title is non-empty.
- Display only the model's `reply_text` in the chat UI by default. Settings can switch the chat UI to show the model's raw returned content for debugging. Other structured fields are consumed by feature logic such as Todo creation.

## Verification

```bash
xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build
```

## Handoff Notes

- Implemented in `Labo/HomeView.swift` using the existing SwiftData `ChatConversation`, `ChatMessage`, and `Attachment` models.
- Chat image files are saved under the app Documents `ChatImages` directory and attached to the sent user message.
- Chat history is grouped by one `ChatConversation` per natural day. Drawer rows show date and user-message turn count only.
- The history drawer is a full-screen overlay above the bottom input and tabs. Selecting a drawer date displays that day's messages in the main chat area.
- Follow-up questions sent while viewing a history date are saved into today's conversation, temporarily rendered in the viewed date, and visible when the Chat tab returns to today.
- Welcome prompt stays centered and is visible only while today's conversation has no user message.
- Chat scrolls to the latest message on entry, after new sends, and after pending AI reply content is replaced by the final response.
- Ordinary chat replies now use `settings.llm.*` values and call `/v1/chat/completions` for OpenAI-compatible providers.
- Todo creation no longer parses raw user input locally. The app asks the model for JSON with `intent`, `reply_text`, `confidence`, and `todo`; low confidence asks for confirmation, empty titles fall through to chat.
- Chat bubbles display `reply_text` only by default. The settings page has a toggle to display the raw model content instead. Structured `todo` data is still consumed by Todo insertion logic.
- Welcome prompt recommendations are actionable buttons and reuse the same send, persistence, intent classification, and reply flow as typed messages.
- Todo records now store structured `description`, `due_date`, `due_time`, `priority`, `source`, and `source_message` data where available.
- Verified with `xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build`.
- Re-verified after the history-date view changes with `xcodebuild -project Labo.xcodeproj -scheme Labo -destination 'generic/platform=iOS Simulator' build`.
- Installed and launched successfully on simulator `65E500E9-16FE-44B8-A474-E2433056008E`.
