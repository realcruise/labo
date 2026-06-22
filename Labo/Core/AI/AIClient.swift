import Foundation

struct AIChatRequest: Identifiable, Codable, Equatable {
    var id: String
    var task: String
    var locale: String
    var messages: [AIChatMessage]

    init(
        id: String = UUID().uuidString,
        task: String,
        locale: String = "zh-CN",
        messages: [AIChatMessage]
    ) {
        self.id = id
        self.task = task
        self.locale = locale
        self.messages = messages
    }
}

struct AIChatMessage: Codable, Equatable {
    var role: String
    var content: String
    var imagePaths: [String] = []

    enum CodingKeys: String, CodingKey {
        case role
        case content
        case imagePaths
    }

    init(role: String, content: String, imagePaths: [String] = []) {
        self.role = role
        self.content = content
        self.imagePaths = imagePaths
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        role = try container.decode(String.self, forKey: .role)
        content = try container.decode(String.self, forKey: .content)
        imagePaths = try container.decodeIfPresent([String].self, forKey: .imagePaths) ?? []
    }
}

private let mobileChatBubbleResponsePrompt = """
回复适合手机聊天气泡展示。不要使用 Markdown 标题、分割线、表格、代码块。可以使用短段落、少量加粗、简单列表。不要写成长篇文章。
"""

struct AIIntentResult: Codable, Equatable {
    var intent: String
    var replyText: String?
    var confidence: Double?
    var todo: AITodoPayload?
    var rawContent = ""

    enum CodingKeys: String, CodingKey {
        case intent
        case replyText = "reply_text"
        case confidence
        case todo
    }
}

struct AITodoPayload: Codable, Equatable {
    var title: String
    var description: String?
    var dueDate: String?
    var dueTime: String?
    var priority: String?
    var source: String?
    var sourceMessage: String?

    enum CodingKeys: String, CodingKey {
        case title
        case description
        case dueDate = "due_date"
        case dueTime = "due_time"
        case priority
        case source
        case sourceMessage = "source_message"
    }
}

protocol AIClient {
    func complete(_ request: AIChatRequest) async throws -> AIChatMessage
}

struct DailyFocusItem: Identifiable, Codable, Equatable {
    var id: String
    var title: String
    var reason: String

    init(id: String = UUID().uuidString, title: String, reason: String = "") {
        self.id = id
        self.title = title
        self.reason = reason
    }
}

struct DailyFocusInput {
    var longTermGoals: String
    var personalProfile: String
    var todos: [String]
    var yesterdayDiary: String
    var yesterdayFood: String
    var locale: String
}

enum DailyFocusStore {
    static func loadItems(_ json: String) -> [DailyFocusItem] {
        guard let data = json.data(using: .utf8),
              let items = try? JSONDecoder().decode([DailyFocusItem].self, from: data) else {
            return []
        }
        return Array(items.prefix(5))
    }

    static func encode(_ items: [DailyFocusItem]) -> String {
        let sanitized = items
            .filter { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .prefix(5)
            .map {
                DailyFocusItem(
                    id: $0.id,
                    title: $0.title.trimmingCharacters(in: .whitespacesAndNewlines),
                    reason: $0.reason.trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
        guard let data = try? JSONEncoder().encode(Array(sanitized)),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }
}

struct DailyFocusService {
    let client: AIClient

    func generate(input: DailyFocusInput) async throws -> [DailyFocusItem] {
        let response = try await client.complete(AIChatRequest(
            task: "daily_focus",
            locale: input.locale,
            messages: [
                AIChatMessage(role: "system", content: systemPrompt(locale: input.locale)),
                AIChatMessage(role: "user", content: userPrompt(input))
            ]
        ))
        return parseItems(from: response.content)
    }

    private func systemPrompt(locale: String) -> String {
        """
        你是一个克制的每日关注事项助手。只根据用户提供的长期目标、个人情况、待办、昨日日记和昨日饮食线索，输出今天值得关注的事项。
        规则：
        - 可以输出 0 条，最多 5 条。
        - 不要编造输入中没有的事实。
        - 事项要具体、可执行、当天可关注。
        - 如果输入不足以形成有价值提醒，输出空数组。
        - 只返回 JSON，不要 Markdown，不要解释。
        JSON 格式：{"items":[{"title":"...","reason":"..."}]}
        回复语言：\(locale)
        """
    }

    private func userPrompt(_ input: DailyFocusInput) -> String {
        """
        长期目标：
        \(emptyPlaceholder(input.longTermGoals))

        个人情况：
        \(emptyPlaceholder(input.personalProfile))

        当前未完成待办：
        \(input.todos.isEmpty ? "无" : input.todos.joined(separator: "\n"))

        昨日日记：
        \(emptyPlaceholder(input.yesterdayDiary))

        昨日饮食线索：
        \(emptyPlaceholder(input.yesterdayFood))
        """
    }

    private func emptyPlaceholder(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "无" : trimmed
    }

    private func parseItems(from content: String) -> [DailyFocusItem] {
        let json = extractJSONObject(from: content)
        guard let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(DailyFocusResponse.self, from: data) else {
            return []
        }

        return decoded.items
            .filter { !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .prefix(5)
            .map {
                DailyFocusItem(
                    title: $0.title.trimmingCharacters(in: .whitespacesAndNewlines),
                    reason: ($0.reason ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                )
            }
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

private struct DailyFocusResponse: Codable {
    var items: [DailyFocusResponseItem]
}

private struct DailyFocusResponseItem: Codable {
    var title: String
    var reason: String?
}

struct MockAIClient: AIClient {
    func complete(_ request: AIChatRequest) async throws -> AIChatMessage {
        AIChatMessage(role: "assistant", content: "AI Gateway 尚未连接。")
    }
}

struct GatewayAIClient: AIClient {
    let baseURL: URL
    let urlSession: URLSession

    init(baseURL: URL, urlSession: URLSession = .shared) {
        self.baseURL = baseURL
        self.urlSession = urlSession
    }

    func complete(_ request: AIChatRequest) async throws -> AIChatMessage {
        var urlRequest = URLRequest(url: baseURL.appendingPathComponent("v1/chat/complete"))
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.httpBody = try JSONEncoder().encode(request)

        CallLogStore.append(
            title: "GatewayAIClient Request",
            body: CallLogStore.requestDump(urlRequest)
        )

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await urlSession.data(for: urlRequest)
            CallLogStore.append(
                title: "GatewayAIClient Response",
                body: CallLogStore.responseDump(response, data: data)
            )
        } catch {
            CallLogStore.append(
                title: "GatewayAIClient Error",
                body: "\(error)"
            )
            throw error
        }
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw AIClientError.gatewayRejected
        }

        return try JSONDecoder().decode(AIChatMessage.self, from: data)
    }
}

enum AIClientError: Error {
    case gatewayRejected
    case missingConfiguration
    case invalidBaseURL
    case emptyResponse
    case rejected(statusCode: Int)
}

struct OpenAICompatibleChatClient: AIClient {
    let baseURL: URL
    let apiKey: String
    let model: String
    let prompt: String
    let urlSession: URLSession

    init(
        baseURL: URL,
        apiKey: String,
        model: String,
        prompt: String = "",
        urlSession: URLSession = .shared
    ) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.model = model
        self.prompt = prompt
        self.urlSession = urlSession
    }

    func complete(_ request: AIChatRequest) async throws -> AIChatMessage {
        let urlRequest = try makeChatCompletionsRequest(request, stream: false)
        CallLogStore.append(
            title: "OpenAICompatibleChatClient Request",
            body: CallLogStore.requestDump(urlRequest)
        )

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await urlSession.data(for: urlRequest)
            CallLogStore.append(
                title: "OpenAICompatibleChatClient Response",
                body: CallLogStore.responseDump(response, data: data)
            )
        } catch {
            CallLogStore.append(
                title: "OpenAICompatibleChatClient Error",
                body: "\(error)"
            )
            throw error
        }
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AIClientError.gatewayRejected
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw AIClientError.rejected(statusCode: httpResponse.statusCode)
        }

        let decoded = try JSONDecoder().decode(OpenAIChatCompletionResponse.self, from: data)
        guard let content = decoded.choices.first?.message.content,
              !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIClientError.emptyResponse
        }

        return AIChatMessage(role: "assistant", content: content)
    }

    func stream(_ request: AIChatRequest) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let urlRequest = try makeChatCompletionsRequest(request, stream: true)
                    CallLogStore.append(
                        title: "OpenAICompatibleChatClient Stream Request",
                        body: CallLogStore.requestDump(urlRequest)
                    )
                    let (bytes, response) = try await urlSession.bytes(for: urlRequest)
                    guard let httpResponse = response as? HTTPURLResponse else {
                        throw AIClientError.gatewayRejected
                    }
                    guard (200..<300).contains(httpResponse.statusCode) else {
                        throw AIClientError.rejected(statusCode: httpResponse.statusCode)
                    }

                    var rawResponse = CallLogStore.responseDump(response, data: nil)
                    rawResponse.append("\nStream Body:\n")
                    for try await line in bytes.lines {
                        rawResponse.append(line)
                        rawResponse.append("\n")
                        guard let chunk = streamContentChunk(from: line) else { continue }
                        continuation.yield(chunk)
                    }
                    CallLogStore.append(
                        title: "OpenAICompatibleChatClient Stream Response",
                        body: rawResponse
                    )
                    continuation.finish()
                } catch {
                    CallLogStore.append(
                        title: "OpenAICompatibleChatClient Stream Error",
                        body: "\(error)"
                    )
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    private func makeChatCompletionsRequest(_ request: AIChatRequest, stream: Bool) throws -> URLRequest {
        guard !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AIClientError.missingConfiguration
        }

        var messages = request.messages
        let trimmedPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        if request.task == "chat" {
            let systemPrompt = [trimmedPrompt, mobileChatBubbleResponsePrompt]
                .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                .joined(separator: "\n\n")
            if !systemPrompt.isEmpty {
                messages.insert(AIChatMessage(role: "system", content: systemPrompt), at: 0)
            }
        }

        var urlRequest = URLRequest(url: chatCompletionsURL)
        urlRequest.httpMethod = "POST"
        urlRequest.timeoutInterval = 60
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            urlRequest.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        urlRequest.httpBody = try JSONEncoder().encode(OpenAIChatCompletionRequest(
            model: model,
            messages: messages.map {
                OpenAIChatCompletionRequestMessage(
                    role: $0.role,
                    content: openAIContent(for: $0)
                )
            },
            stream: stream ? true : nil,
            enableThinking: shouldDisableQwenThinking ? false : nil,
            enableSearch: shouldEnableWebSearch(for: request) ? true : nil,
            searchOptions: shouldEnableWebSearch(for: request)
                ? OpenAIChatCompletionSearchOptions(enableSearchExtension: true)
                : nil
        ))
        return urlRequest
    }

    private func openAIContent(for message: AIChatMessage) -> OpenAIChatCompletionRequestContent {
        let imageURLs = message.imagePaths.compactMap {
            ChatAttachmentStore.imageDataURL(for: $0)
        }
        guard !imageURLs.isEmpty else {
            return .text(message.content)
        }

        var parts: [OpenAIChatCompletionContentPart] = []
        if !message.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            parts.append(.text(message.content))
        }
        parts.append(contentsOf: imageURLs.map { .imageURL($0) })
        return .parts(parts)
    }

    private func streamContentChunk(from line: String) -> String? {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("data:") else { return nil }

        let payload = trimmed.dropFirst("data:".count).trimmingCharacters(in: .whitespacesAndNewlines)
        guard payload != "[DONE]", let data = payload.data(using: .utf8) else { return nil }

        let decoded = try? JSONDecoder().decode(OpenAIChatCompletionStreamResponse.self, from: data)
        return decoded?.choices.first?.delta.content
    }

    private var chatCompletionsURL: URL {
        if baseURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).hasSuffix("v1") {
            return baseURL.appendingPathComponent("chat/completions")
        }

        return baseURL.appendingPathComponent("v1/chat/completions")
    }

    private var shouldDisableQwenThinking: Bool {
        let normalizedModel = model.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let normalizedHost = baseURL.host?.lowercased() ?? ""
        return normalizedModel.contains("qwen")
            || normalizedModel.contains("qwq")
            || normalizedHost.contains("dashscope")
            || normalizedHost.contains("aliyuncs")
    }

    private func shouldEnableWebSearch(for request: AIChatRequest) -> Bool {
        request.task == "chat"
    }
}

private struct OpenAIChatCompletionRequest: Codable {
    var model: String
    var messages: [OpenAIChatCompletionRequestMessage]
    var stream: Bool?
    var enableThinking: Bool?
    var enableSearch: Bool?
    var searchOptions: OpenAIChatCompletionSearchOptions?

    enum CodingKeys: String, CodingKey {
        case model
        case messages
        case stream
        case enableThinking = "enable_thinking"
        case enableSearch = "enable_search"
        case searchOptions = "search_options"
    }
}

private struct OpenAIChatCompletionSearchOptions: Codable {
    var enableSearchExtension: Bool

    enum CodingKeys: String, CodingKey {
        case enableSearchExtension = "enable_search_extension"
    }
}

private struct OpenAIChatCompletionRequestMessage: Codable {
    var role: String
    var content: OpenAIChatCompletionRequestContent
}

private enum OpenAIChatCompletionRequestContent: Codable {
    case text(String)
    case parts([OpenAIChatCompletionContentPart])

    func encode(to encoder: Encoder) throws {
        switch self {
        case .text(let value):
            var container = encoder.singleValueContainer()
            try container.encode(value)
        case .parts(let value):
            var container = encoder.singleValueContainer()
            try container.encode(value)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(String.self) {
            self = .text(value)
            return
        }
        self = .parts(try container.decode([OpenAIChatCompletionContentPart].self))
    }
}

private enum OpenAIChatCompletionContentPart: Codable {
    case text(String)
    case imageURL(String)

    private enum CodingKeys: String, CodingKey {
        case type
        case text
        case imageURL = "image_url"
    }

    private enum ImageURLCodingKeys: String, CodingKey {
        case url
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .text(let value):
            try container.encode("text", forKey: .type)
            try container.encode(value, forKey: .text)
        case .imageURL(let value):
            try container.encode("image_url", forKey: .type)
            var imageURLContainer = container.nestedContainer(keyedBy: ImageURLCodingKeys.self, forKey: .imageURL)
            try imageURLContainer.encode(value, forKey: .url)
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "text":
            self = .text(try container.decode(String.self, forKey: .text))
        case "image_url":
            let imageURLContainer = try container.nestedContainer(keyedBy: ImageURLCodingKeys.self, forKey: .imageURL)
            self = .imageURL(try imageURLContainer.decode(String.self, forKey: .url))
        default:
            throw DecodingError.dataCorruptedError(forKey: .type, in: container, debugDescription: "Unsupported content part type: \(type)")
        }
    }
}

private struct OpenAIChatCompletionResponseMessage: Codable {
    var role: String
    var content: String
}

private struct OpenAIChatCompletionResponse: Codable {
    var choices: [OpenAIChatCompletionChoice]
}

private struct OpenAIChatCompletionChoice: Codable {
    var message: OpenAIChatCompletionResponseMessage
}

private struct OpenAIChatCompletionStreamResponse: Codable {
    var choices: [OpenAIChatCompletionStreamChoice]
}

private struct OpenAIChatCompletionStreamChoice: Codable {
    var delta: OpenAIChatCompletionStreamDelta
}

private struct OpenAIChatCompletionStreamDelta: Codable {
    var content: String?
}
