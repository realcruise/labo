import Foundation

struct AIIntentClassifier {
    static let todoConfidenceThreshold = 0.7

    let client: OpenAICompatibleChatClient

    func classify(userInput: String, locale: String = "zh-CN") async throws -> AIIntentResult {
        let now = ISO8601DateFormatter().string(from: Date())
        let systemPrompt = """
        你是 Labo 首页对话的意图识别器。只返回 JSON，不要返回 Markdown。
        根据用户输入判断 intent：
        - create_todo：用户明确要求新增待办、提醒、安排任务。
        - chat：普通问答、闲聊、总结、解释、无法明确判断。

        返回格式：
        {
          "intent": "create_todo" 或 "chat",
          "reply_text": "首页对话中要展示给用户的回复文本",
          "confidence": 0.0 到 1.0,
          "todo": {
            "title": "待办标题，必填；不是 create_todo 时为空字符串",
            "description": "",
            "due_date": "YYYY-MM-DD 或空字符串",
            "due_time": "HH:mm 或空字符串",
            "priority": "low|normal|high",
            "source": "chat",
            "source_message": "用户原始输入"
          }
        }
        当前时间：\(now)
        当前语言：\(locale)
        对话区只能展示 reply_text。todo 字段只给业务逻辑使用，不能把 todo JSON 或内部字段解释展示给用户。
        当 intent=create_todo 且 title 有效时，reply_text 应是自然语言成功反馈，例如“已帮你新增待办：整理销售数据”。
        当 intent=chat 时，reply_text 应直接回答用户问题。
        低置信度或不确定时必须返回 intent=chat。
        """

        let response = try await client.complete(AIChatRequest(
            task: "intent_classification",
            locale: locale,
            messages: [
                AIChatMessage(role: "system", content: systemPrompt),
                AIChatMessage(role: "user", content: userInput)
            ]
        ))

        guard let data = extractJSONObject(from: response.content).data(using: .utf8) else {
            throw AIClientError.emptyResponse
        }

        var result = try JSONDecoder().decode(AIIntentResult.self, from: data)
        result.rawContent = response.content
        return result
    }

    static func isConfidentTodo(_ result: AIIntentResult) -> Bool {
        result.intent == "create_todo"
            && (result.confidence ?? 0) >= Self.todoConfidenceThreshold
            && !(result.todo?.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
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
}
