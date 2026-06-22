# Labo Tasks

Last updated: 2026-06-03

## Status Legend

- `todo`: ready to start.
- `in_progress`: assigned to an active chat.
- `blocked`: needs user input or another task.
- `done`: implemented and verified.

## Active Task Board

| ID | Status | Area | Task | File |
| --- | --- | --- | --- | --- |
| 001 | todo | Home | Split home shell into safer subviews when behavior work starts | `docs/tasks/001-home-shell-refactor.md` |
| 002 | done | Chat | Implement chat message list and send flow skeleton | `docs/tasks/002-chat-message-flow.md` |
| 003 | todo | Core | Define shared app tab routing model | `docs/tasks/003-tab-routing.md` |
| 004 | done | Todo | Build lightweight todo Inbox with local CRUD | `docs/tasks/004-todo-placeholder.md` |
| 005 | done | Journal | Build local diary module with calendar, CRUD, images, and persistence | `docs/tasks/005-journal-placeholder.md` |
| 006 | todo | Stats | Build first stats tab placeholder screen | `docs/tasks/006-stats-placeholder.md` |
| 007 | done | Core | Establish local-first SwiftData storage and AI Gateway boundary | `docs/tasks/007-local-storage-ai-boundary.md` |
| 008 | done | Core | Add settings overview for model, speech, and app configuration | `docs/tasks/008-settings-overview.md` |
| 009 | done | Chat | Add direct iFlytek speech input for home chat | `docs/tasks/009-volc-speech-input.md` |
| 010 | done | Core | Clean up project structure and Xcode references | `docs/tasks/010-project-structure-cleanup.md` |
| 011 | done | Core | Mitigate memory-pressure kills from local ASR, logs, and images | `docs/tasks/011-kill-mitigation.md` |

## Assignment Rules

- One chat should own one task file at a time.
- A chat may mark a task `in_progress` at the start.
- A chat must mark a task `done` only after the verification listed in the task passes.
- If a task requires files outside its allowed scope, update the task file with the reason before editing.
- If two tasks need the same file, finish or merge one task before starting the other.

## Suggested Next Step

Start with task 003 if you want bottom tabs to navigate between feature areas.

Start with task 002 if you want the home input to become a real chat entry point first.
