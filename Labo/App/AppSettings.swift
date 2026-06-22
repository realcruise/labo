import Foundation

enum AppSettingsKey {
    static let llmProvider = "settings.llm.provider"
    static let llmAPIKey = "settings.llm.apiKey"
    static let llmModel = "settings.llm.model"
    static let llmBaseURL = "settings.llm.baseURL"
    static let llmPrompt = "settings.llm.prompt"
    static let llmProfiles = "settings.llm.profiles"
    static let activeLLMProfileID = "settings.llm.activeProfileID"
    static let intentLLMAPIKey = "settings.intentLLM.apiKey"
    static let intentLLMModel = "settings.intentLLM.model"
    static let intentLLMBaseURL = "settings.intentLLM.baseURL"
    static let responseLocale = "settings.app.responseLocale"
    static let chatShowRawAIResponse = "settings.chat.showRawAIResponse"
    static let chatShowInputHints = "settings.chat.showInputHints"
    static let personalLongTermGoals = "settings.personal.longTermGoals"
    static let personalProfile = "settings.personal.profile"
    static let dailyFocusItems = "settings.dailyFocus.items"
    static let dailyFocusDate = "settings.dailyFocus.date"
    static let speechAPIKey = "settings.speech.apiKey"
    static let speechAppId = "settings.speech.appId"
    static let speechAPISecret = "settings.speech.apiSecret"
    static let speechEndpoint = "settings.speech.endpoint"
    static let speechLanguage = "settings.speech.language"
    static let speechRecognizedLanguage = "settings.speech.recognizedLanguage"
}

enum LLMProvider: String, CaseIterable, Identifiable {
    case openAI = "OpenAI"
    case customGateway = "自定义网关"

    var id: String { rawValue }
}

struct LLMProfile: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var provider: String
    var apiKey: String
    var model: String
    var baseURL: String
    var prompt: String

    init(
        id: String = UUID().uuidString,
        name: String,
        provider: String,
        apiKey: String,
        model: String,
        baseURL: String,
        prompt: String
    ) {
        self.id = id
        self.name = name
        self.provider = provider
        self.apiKey = apiKey
        self.model = model
        self.baseURL = baseURL
        self.prompt = prompt
    }

    var displayName: String {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            return trimmedName
        }

        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedModel.isEmpty ? "未命名配置" : trimmedModel
    }

    var settings: LLMSettings {
        LLMSettings(
            provider: provider,
            apiKey: apiKey,
            model: model,
            baseURL: baseURL,
            prompt: prompt
        )
    }
}

enum LLMProfileStore {
    static func decode(_ profilesJSON: String) -> [LLMProfile] {
        guard let data = profilesJSON.data(using: .utf8),
              let profiles = try? JSONDecoder().decode([LLMProfile].self, from: data) else {
            return []
        }
        return profiles
    }

    static func encode(_ profiles: [LLMProfile]) -> String {
        guard let data = try? JSONEncoder().encode(profiles),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    static func legacyProfile(
        provider: String,
        apiKey: String,
        model: String,
        baseURL: String,
        prompt: String
    ) -> LLMProfile {
        LLMProfile(
            name: "默认配置",
            provider: provider.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? LLMProvider.openAI.rawValue : provider,
            apiKey: apiKey,
            model: model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "gpt-4.1-mini" : model,
            baseURL: baseURL,
            prompt: prompt
        )
    }

    static func normalizedProfiles(
        profilesJSON: String,
        provider: String,
        apiKey: String,
        model: String,
        baseURL: String,
        prompt: String
    ) -> [LLMProfile] {
        let decoded = decode(profilesJSON)
        return decoded.isEmpty
            ? [legacyProfile(provider: provider, apiKey: apiKey, model: model, baseURL: baseURL, prompt: prompt)]
            : decoded
    }

    static func activeProfile(
        profilesJSON: String,
        activeProfileID: String,
        provider: String,
        apiKey: String,
        model: String,
        baseURL: String,
        prompt: String
    ) -> LLMProfile {
        let profiles = normalizedProfiles(
            profilesJSON: profilesJSON,
            provider: provider,
            apiKey: apiKey,
            model: model,
            baseURL: baseURL,
            prompt: prompt
        )
        return profiles.first { $0.id == activeProfileID } ?? profiles[0]
    }
}

struct LLMSettings {
    var provider: String
    var apiKey: String
    var model: String
    var baseURL: String
    var prompt: String

    var trimmedProvider: String {
        let value = provider.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? LLMProvider.openAI.rawValue : value
    }

    var trimmedAPIKey: String {
        apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedModel: String {
        model.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func chatBaseURL() -> URL? {
        let rawBaseURL = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        let baseURLString = rawBaseURL.isEmpty && trimmedProvider == LLMProvider.openAI.rawValue
            ? "https://api.openai.com"
            : rawBaseURL
        guard !baseURLString.isEmpty else { return nil }

        let normalized = baseURLString.contains("://") ? baseURLString : "http://\(baseURLString)"
        return URL(string: normalized)
    }

    func modelsURL() -> URL? {
        guard let baseURL = chatBaseURL() else { return nil }
        if baseURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).hasSuffix("v1") {
            return baseURL.appendingPathComponent("models")
        }
        return baseURL.appendingPathComponent("v1/models")
    }

    func makeChatClient() throws -> OpenAICompatibleChatClient {
        guard !trimmedModel.isEmpty else {
            throw AIClientError.missingConfiguration
        }
        guard !trimmedAPIKey.isEmpty else {
            throw AIClientError.missingConfiguration
        }
        guard let baseURL = chatBaseURL() else {
            throw AIClientError.invalidBaseURL
        }

        return OpenAICompatibleChatClient(
            baseURL: baseURL,
            apiKey: trimmedAPIKey,
            model: trimmedModel,
            prompt: prompt
        )
    }
}

struct IntentLLMSettings {
    static let defaultBaseURL = "https://api.deepseek.com"
    static let defaultModel = "deepseek-v4-flash"

    var apiKey: String
    var model: String
    var baseURL: String

    var trimmedAPIKey: String {
        apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedModel: String {
        let value = model.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? Self.defaultModel : value
    }

    var trimmedBaseURL: String {
        let value = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? Self.defaultBaseURL : value
    }

    func chatBaseURL() -> URL? {
        let normalized = trimmedBaseURL.contains("://") ? trimmedBaseURL : "https://\(trimmedBaseURL)"
        return URL(string: normalized)
    }

    func makeChatClient() throws -> OpenAICompatibleChatClient {
        guard !trimmedAPIKey.isEmpty else {
            throw AIClientError.missingConfiguration
        }
        guard let baseURL = chatBaseURL() else {
            throw AIClientError.invalidBaseURL
        }

        return OpenAICompatibleChatClient(
            baseURL: baseURL,
            apiKey: trimmedAPIKey,
            model: trimmedModel
        )
    }
}

struct ChatSettings {
    var responseLocale: String
    var showRawAIResponse: Bool
}

enum XFYunSpeechSettings {
    static let defaultEndpoint = "wss://iat.cn-huabei-1.xf-yun.com/v1"
    static let defaultLanguage = ""

    static func normalizedEndpoint(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty
            || trimmed.contains("bytedance.com")
            || trimmed.contains("volcengine")
            || trimmed.contains("iflyaisol.com") {
            return defaultEndpoint
        }
        return trimmed
    }

    static func migrateLegacyValues() {
        let defaults = UserDefaults.standard
        let endpoint = defaults.string(forKey: AppSettingsKey.speechEndpoint) ?? ""
        let normalized = normalizedEndpoint(endpoint)
        if endpoint != normalized {
            defaults.set(normalized, forKey: AppSettingsKey.speechEndpoint)
        }

        let language = (defaults.string(forKey: AppSettingsKey.speechLanguage) ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if language == "autodialect" {
            defaults.set(defaultLanguage, forKey: AppSettingsKey.speechLanguage)
        }

        defaults.removeObject(forKey: AppSettingsKey.speechRecognizedLanguage)
        defaults.removeObject(forKey: "settings.speech.appKey")
        defaults.removeObject(forKey: "settings.speech.accessKey")
        defaults.removeObject(forKey: "settings.speech.resourceId")
    }
}
