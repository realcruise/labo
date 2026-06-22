import Foundation
import SwiftData

@MainActor
struct ChatService {
    let modelContext: ModelContext
    let todos: [TodoItem]
    let llmSettings: LLMSettings
    let intentLLMSettings: IntentLLMSettings
    let chatSettings: ChatSettings
    let updateTransientMessage: (String, String, [String]?) -> Void
    let updateConversation: (String, Date) -> Void

    func handleAIIntentAndReply(
        pendingReply: ChatMessage,
        conversationId: String,
        userInput: String,
        history: [AIChatMessage]
    ) async {
        let localTodo = localTodoCandidate(from: userInput)

        if let result = try? await classifyIntent(userInput: userInput) {
            let replyText = (result.replyText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let modelDisplayText = displayText(for: result, fallback: replyText)

            if AIIntentClassifier.isConfidentTodo(result), let todo = result.todo {
                finishTodoReply(
                    pendingReply,
                    todo: todo,
                    sourceMessage: userInput,
                    successMessage: modelDisplayText.isEmpty ? "已帮你新增待办：\(todo.title)" : modelDisplayText,
                    conversationId: conversationId
                )
                return
            }
        }

        if let localTodo {
            finishTodoReply(
                pendingReply,
                todo: localTodo,
                sourceMessage: userInput,
                successMessage: "已帮你新增待办：\(localTodo.title)",
                conversationId: conversationId
            )
            return
        }

        do {
            let client = try llmSettings.makeChatClient()
            let request = AIChatRequest(
                task: "chat",
                locale: chatSettings.responseLocale,
                messages: history
            )
            var streamedContent = ""
            var displayedContent = ""
            var lastDisplayUpdate = Date.distantPast
            for try await chunk in client.stream(request) {
                streamedContent += chunk
                if shouldFlushStreamedReply(
                    displayedContent: displayedContent,
                    streamedContent: streamedContent,
                    lastDisplayUpdate: lastDisplayUpdate
                ) {
                    displayedContent = streamedContent
                    lastDisplayUpdate = Date()
                    pendingReply.content = displayedContent
                    pendingReply.updatedAt = lastDisplayUpdate
                    updateTransientMessage(pendingReply.id, displayedContent, nil)
                }
            }

            let finalContent = streamedContent.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !finalContent.isEmpty else {
                throw AIClientError.emptyResponse
            }
            if displayedContent != streamedContent {
                displayedContent = streamedContent
                pendingReply.content = displayedContent
                pendingReply.updatedAt = Date()
                updateTransientMessage(pendingReply.id, displayedContent, nil)
            }

            if let embeddedIntent = decodeIntentResult(from: streamedContent),
               embeddedIntent.intent == "create_todo",
               (embeddedIntent.confidence ?? 0) >= AIIntentClassifier.todoConfidenceThreshold,
               let todo = embeddedIntent.todo,
               !todo.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let embeddedReplyText = (embeddedIntent.replyText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                let embeddedDisplayText = chatSettings.showRawAIResponse ? streamedContent : embeddedReplyText
                finishTodoReply(
                    pendingReply,
                    todo: todo,
                    sourceMessage: userInput,
                    successMessage: embeddedDisplayText.isEmpty ? "已帮你新增待办：\(todo.title)" : embeddedDisplayText,
                    conversationId: conversationId
                )
                return
            }

            pendingReply.content = streamedContent
            pendingReply.status = "sent"
            pendingReply.updatedAt = Date()
        } catch {
            pendingReply.content = aiErrorMessage(for: error)
            pendingReply.status = "failed"
            pendingReply.updatedAt = Date()
        }

        finishReply(pendingReply, conversationId: conversationId)
    }

    private func classifyIntent(userInput: String) async throws -> AIIntentResult {
        let client = try intentLLMSettings.makeChatClient()
        return try await AIIntentClassifier(client: client).classify(
            userInput: userInput,
            locale: chatSettings.responseLocale
        )
    }

    private func finishTodoReply(
        _ pendingReply: ChatMessage,
        todo: AITodoPayload,
        sourceMessage: String,
        successMessage: String,
        conversationId: String
    ) {
        if TodoService.create(
            from: todo,
            sourceMessage: sourceMessage,
            todos: todos,
            modelContext: modelContext
        ) {
            pendingReply.content = successMessage
            pendingReply.status = "sent"
        } else {
            pendingReply.content = "待办新增失败，你可以稍后再试。"
            pendingReply.status = "failed"
        }
        pendingReply.updatedAt = Date()
        finishReply(pendingReply, conversationId: conversationId)
    }

    private func finishReply(_ pendingReply: ChatMessage, conversationId: String) {
        updateTransientMessage(pendingReply.id, pendingReply.content, nil)
        updateConversation(conversationId, pendingReply.updatedAt)
        try? modelContext.save()
    }

    private func shouldFlushStreamedReply(
        displayedContent: String,
        streamedContent: String,
        lastDisplayUpdate: Date
    ) -> Bool {
        let pendingText = String(streamedContent.dropFirst(displayedContent.count))
        guard !pendingText.isEmpty else { return false }

        let elapsed = Date().timeIntervalSince(lastDisplayUpdate)
        if displayedContent.isEmpty {
            return pendingText.count >= 8 || pendingText.containsNaturalPause
        }
        if pendingText.count >= 36 {
            return true
        }
        if elapsed >= 0.08, pendingText.count >= 8 {
            return true
        }
        if elapsed >= 0.12, pendingText.containsNaturalPause {
            return true
        }
        return elapsed >= 0.22
    }

    private func displayText(for result: AIIntentResult, fallback: String) -> String {
        if chatSettings.showRawAIResponse {
            return result.rawContent.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return fallback
    }

    private func aiErrorMessage(for error: Error) -> String {
        if let clientError = error as? AIClientError {
            switch clientError {
            case .missingConfiguration:
                return "大模型配置不完整。请在设置里填写模型名和 API Key。"
            case .invalidBaseURL:
                return "Base URL 无效。OpenAI 可留空，自定义网关请填写服务地址。"
            case .rejected(let statusCode):
                if statusCode == 401 || statusCode == 403 {
                    return "模型服务拒绝访问，请检查 API Key 或权限。"
                }
                return "模型服务返回 HTTP \(statusCode)。"
            case .emptyResponse:
                return "模型服务返回了空回复。"
            case .gatewayRejected:
                return "模型服务没有返回有效响应。"
            }
        }

        return "调用大模型失败：\(error.localizedDescription)"
    }

    private func localTodoCandidate(from input: String) -> AITodoPayload? {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let normalized = text.lowercased()
        let triggers = [
            "提醒我", "记得", "待办", "代办", "todo", "to-do", "加入待办", "添加待办",
            "加到待办", "新增待办", "增加待办", "增加代办", "加个待办", "加个代办",
            "安排一下", "帮我记", "需要做", "要做"
        ]
        guard triggers.contains(where: { normalized.contains($0.lowercased()) }) else {
            return nil
        }

        let title = cleanedTodoTitle(from: text)
        guard !title.isEmpty else { return nil }

        return AITodoPayload(
            title: title,
            description: "",
            dueDate: localDueDate(from: text),
            dueTime: localDueTime(from: text),
            priority: normalized.contains("重要") || normalized.contains("紧急") ? "high" : "normal",
            source: "chat",
            sourceMessage: text
        )
    }

    private func cleanedTodoTitle(from input: String) -> String {
        var title = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let removablePhrases = [
            "请", "帮我", "麻烦", "提醒我", "记得", "加入待办", "添加待办",
            "加到待办", "新增待办", "增加待办", "增加代办", "加个待办", "加个代办",
            "待办", "代办", "todo", "to-do", "安排一下", "帮我记"
        ]

        for phrase in removablePhrases {
            title = title.replacingOccurrences(of: phrase, with: "")
        }

        let leadingTimePhrases = ["今天", "明天", "后天", "上午", "中午", "下午", "晚上", "今晚", "明早", "明晚"]
        for phrase in leadingTimePhrases {
            if title.hasPrefix(phrase) {
                title.removeFirst(phrase.count)
            }
        }

        title = title.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
        return title.isEmpty ? input.trimmingCharacters(in: .whitespacesAndNewlines) : title
    }

    private func localDueDate(from input: String) -> String? {
        let calendar = Calendar.current
        let today = Date()

        if input.contains("后天"),
           let date = calendar.date(byAdding: .day, value: 2, to: today) {
            return Self.storageDateFormatter.string(from: date)
        }

        if input.contains("明天") || input.contains("明早") || input.contains("明晚"),
           let date = calendar.date(byAdding: .day, value: 1, to: today) {
            return Self.storageDateFormatter.string(from: date)
        }

        if input.contains("今天") || input.contains("今晚") {
            return Self.storageDateFormatter.string(from: today)
        }

        return nil
    }

    private func localDueTime(from input: String) -> String? {
        if input.contains("凌晨") {
            return "06:00"
        }
        if input.contains("早上") || input.contains("上午") || input.contains("明早") {
            return "09:00"
        }
        if input.contains("中午") {
            return "12:00"
        }
        if input.contains("下午") {
            return "15:00"
        }
        if input.contains("晚上") || input.contains("今晚") || input.contains("明晚") {
            return "20:00"
        }
        return nil
    }

    private func decodeIntentResult(from content: String) -> AIIntentResult? {
        let json = extractJSONObject(from: content)
        guard let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(AIIntentResult.self, from: data)
    }

    private func extractJSONObject(from content: String) -> String {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("{"), trimmed.hasSuffix("}") {
            return trimmed
        }

        guard let start = trimmed.firstIndex(of: "{"),
              let end = trimmed.lastIndex(of: "}") else {
            return trimmed
        }

        return String(trimmed[start...end])
    }

    private static let storageDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

private extension String {
    var containsNaturalPause: Bool {
        contains { character in
            character.isNewline || "，。！？；、,.!?;:：".contains(character)
        }
    }
}
