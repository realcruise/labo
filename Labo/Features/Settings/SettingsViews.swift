import SwiftUI
import UIKit

struct SettingsGlyph: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 0, y: 1))
            path.addLine(to: CGPoint(x: size.width, y: 1))
            path.move(to: CGPoint(x: 0, y: size.height - 1))
            path.addLine(to: CGPoint(x: size.width * 0.56, y: size.height - 1))
            context.stroke(path, with: .color(.black), lineWidth: 2)
        }
    }
}

struct SettingsOverviewView: View {
    @AppStorage(AppSettingsKey.llmProvider) private var llmProvider = LLMProvider.openAI.rawValue
    @AppStorage(AppSettingsKey.llmAPIKey) private var llmAPIKey = ""
    @AppStorage(AppSettingsKey.llmModel) private var llmModel = "gpt-4.1-mini"
    @AppStorage(AppSettingsKey.llmBaseURL) private var llmBaseURL = ""
    @AppStorage(AppSettingsKey.llmPrompt) private var llmPrompt = ""
    @AppStorage(AppSettingsKey.llmProfiles) private var llmProfilesJSON = ""
    @AppStorage(AppSettingsKey.activeLLMProfileID) private var activeLLMProfileID = ""
    @AppStorage(AppSettingsKey.intentLLMAPIKey) private var intentLLMAPIKey = ""
    @AppStorage(AppSettingsKey.intentLLMModel) private var intentLLMModel = IntentLLMSettings.defaultModel
    @AppStorage(AppSettingsKey.intentLLMBaseURL) private var intentLLMBaseURL = IntentLLMSettings.defaultBaseURL
    @AppStorage(AppSettingsKey.speechAPIKey) private var speechAPIKey = ""
    @AppStorage(AppSettingsKey.speechAppId) private var speechAppId = ""
    @AppStorage(AppSettingsKey.speechAPISecret) private var speechAPISecret = ""
    @AppStorage(AppSettingsKey.speechEndpoint) private var speechEndpoint = XFYunSpeechSettings.defaultEndpoint
    @AppStorage(AppSettingsKey.speechLanguage) private var speechLanguage = XFYunSpeechSettings.defaultLanguage
    @AppStorage("settings.app.offlineFirst") private var offlineFirst = true
    @AppStorage(AppSettingsKey.responseLocale) private var responseLocale = "zh-CN"
    @AppStorage(AppSettingsKey.chatShowRawAIResponse) private var showRawAIResponse = false
    @AppStorage(AppSettingsKey.chatShowInputHints) private var showInputHints = true
    @AppStorage(AppSettingsKey.personalLongTermGoals) private var personalLongTermGoals = ""
    @AppStorage(AppSettingsKey.personalProfile) private var personalProfile = ""

    @State private var isValidatingLLMAccess = false
    @State private var llmValidationMessage = "尚未验证"
    @State private var llmValidationSucceeded: Bool?
    @State private var llmProfiles: [LLMProfile] = []
    @State private var isValidatingSpeechAccess = false
    @State private var speechValidationMessage = "尚未验证"
    @State private var speechValidationSucceeded: Bool?
    @State private var isPromptEditorPresented = false
    @State private var promptDraft = ""

    var body: some View {
        settingsHomeForm
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                XFYunSpeechSettings.migrateLegacyValues()
                loadLLMProfiles()
            }
            .sheet(isPresented: $isPromptEditorPresented) {
                NavigationStack {
                    ZStack(alignment: .topLeading) {
                        if promptDraft.isEmpty {
                            Text("输入调用大模型时一并发送的 Prompt")
                                .font(.system(size: 15))
                                .foregroundStyle(Color(hex: 0x9A9A9A))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 18)
                        }

                        TextEditor(text: $promptDraft)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .scrollContentBackground(.hidden)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                    .navigationTitle("调用 Prompt")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("取消") {
                                isPromptEditorPresented = false
                            }
                        }

                        ToolbarItem(placement: .topBarTrailing) {
                            Button("保存") {
                                savePromptDraft()
                            }
                            .fontWeight(.semibold)
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
    }

    private var settingsHomeForm: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image("Avatar")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 58, height: 58)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Cruise")
                            .font(.system(size: 20, weight: .semibold))
                        Text("Labo 本机配置")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()
                }
                .padding(.vertical, 6)
            }

            Section {
                settingsNavigationRow(
                    title: "大模型",
                    subtitle: activeModelSummary,
                    systemImage: "brain.head.profile",
                    tint: Color(hex: 0x3478F6)
                ) {
                    modelSettingsPage
                }

                settingsNavigationRow(
                    title: "意图识别",
                    subtitle: intentModelSummary,
                    systemImage: "point.3.connected.trianglepath.dotted",
                    tint: Color(hex: 0xAF52DE)
                ) {
                    intentModelSettingsPage
                }

                settingsNavigationRow(
                    title: "语音识别",
                    subtitle: speechSettingsSummary,
                    systemImage: "waveform",
                    tint: Color(hex: 0x30B0C7)
                ) {
                    speechSettingsPage
                }
            }

            Section {
                settingsNavigationRow(
                    title: "我的信息",
                    subtitle: personalInfoSummary,
                    systemImage: "person.text.rectangle",
                    tint: Color(hex: 0xFF2D55)
                ) {
                    personalInfoSettingsPage
                }

                settingsNavigationRow(
                    title: "聊天与显示",
                    subtitle: chatDisplaySummary,
                    systemImage: "bubble.left.and.bubble.right.fill",
                    tint: Color(hex: 0x34C759)
                ) {
                    chatDisplaySettingsPage
                }

                settingsNavigationRow(
                    title: "数据与隐私",
                    subtitle: dataSettingsSummary,
                    systemImage: "internaldrive.fill",
                    tint: Color(hex: 0x8E8E93)
                ) {
                    dataSettingsPage
                }

                settingsNavigationRow(
                    title: "调用日志",
                    subtitle: "仅保留当天原始记录",
                    systemImage: "doc.plaintext",
                    tint: Color(hex: 0x5856D6)
                ) {
                    CallLogTextView()
                }
            }

            Section {
                settingsNavigationRow(
                    title: "密钥管理",
                    subtitle: "清空 API Key 与语音密钥",
                    systemImage: "key.fill",
                    tint: Color(hex: 0xFF9500)
                ) {
                    keyManagementSettingsPage
                }
            }
        }
        .formStyle(.grouped)
        .scrollDismissesKeyboard(.interactively)
    }

    private var modelSettingsPage: some View {
        Form {
            modelSection
            llmValidationSection
        }
        .formStyle(.grouped)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("大模型")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var intentModelSettingsPage: some View {
        Form {
            intentModelSection
        }
        .formStyle(.grouped)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("意图识别")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var speechSettingsPage: some View {
        Form {
            cloudSpeechSection
            speechValidationSection
        }
        .formStyle(.grouped)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("语音识别")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var chatDisplaySettingsPage: some View {
        Form {
            chatDisplaySection
        }
        .formStyle(.grouped)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("聊天与显示")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var personalInfoSettingsPage: some View {
        Form {
            personalInfoSection
        }
        .formStyle(.grouped)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("我的信息")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var dataSettingsPage: some View {
        Form {
            dataSection
        }
        .formStyle(.grouped)
        .navigationTitle("数据与隐私")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var keyManagementSettingsPage: some View {
        Form {
            keyManagementSection
        }
        .formStyle(.grouped)
        .navigationTitle("密钥管理")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func settingsNavigationRow<Destination: View>(
        title: String,
        subtitle: String,
        systemImage: String,
        tint: Color,
        @ViewBuilder destination: () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(tint)
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 30, height: 30)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private var modelSection: some View {
        Section {
            if !llmProfiles.isEmpty {
                Picker("当前配置", selection: $activeLLMProfileID) {
                    ForEach(llmProfiles) { profile in
                        Text(profile.displayName).tag(profile.id)
                    }
                }
                .onChange(of: activeLLMProfileID) {
                    syncActiveProfileToLegacySettings()
                    resetLLMValidation()
                }
            }

            settingsTextField("配置名称", text: profileTextBinding(\.name), placeholder: "例如：百炼 Qwen")

            Picker("服务商", selection: profileTextBinding(\.provider)) {
                Text("OpenAI").tag("OpenAI")
                Text("自定义网关").tag("自定义网关")
            }

            settingsTextField("模型名", text: profileTextBinding(\.model), placeholder: "gpt-4.1-mini")

            settingsSecureField("API Key", text: profileTextBinding(\.apiKey), placeholder: "可选")

            settingsTextField("Base URL", text: profileTextBinding(\.baseURL), placeholder: "可选", keyboardType: .URL)

            Button {
                openPromptEditor()
            } label: {
                HStack {
                    Text("调用 Prompt")
                    Spacer()
                    Text(activeLLMProfile?.prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? "已编辑" : "未编辑")
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(.primary)

            Button {
                addLLMProfile()
            } label: {
                Label("新增模型配置", systemImage: "plus")
            }

            Button {
                duplicateActiveLLMProfile()
            } label: {
                Label("复制当前配置", systemImage: "doc.on.doc")
            }
            .disabled(activeLLMProfile == nil)

            if llmProfiles.count > 1 {
                Button(role: .destructive) {
                    deleteActiveLLMProfile()
                } label: {
                    Label("删除当前配置", systemImage: "trash")
                }
            }
        } header: {
            Text("大模型")
        } footer: {
            Text("可保存多套 OpenAI 兼容配置；首页聊天会使用当前配置。OpenAI 未填写 Base URL 时默认使用官方接口。")
        }
    }

    private var intentModelSection: some View {
        Section {
            settingsTextField("模型名", text: $intentLLMModel, placeholder: IntentLLMSettings.defaultModel)

            settingsSecureField("API Key", text: $intentLLMAPIKey, placeholder: "DeepSeek API Key")

            settingsTextField("Base URL", text: $intentLLMBaseURL, placeholder: IntentLLMSettings.defaultBaseURL, keyboardType: .URL)
        } header: {
            Text("意图识别模型")
        } footer: {
            Text("首页会先用 DeepSeek Flash 判断输入类型；分类失败时会降级到本地待办规则或普通聊天。")
        }
    }

    private var llmValidationSection: some View {
        Section {
            Button {
                Task {
                    await validateLLMAccess()
                }
            } label: {
                HStack {
                    Label(isValidatingLLMAccess ? "验证中..." : "验证大模型接入", systemImage: "network")
                    Spacer()
                    if isValidatingLLMAccess {
                        ProgressView()
                    }
                }
            }
            .disabled(isValidatingLLMAccess)

            validationStatusRow(
                iconName: validationIconName,
                color: validationColor,
                message: llmValidationMessage
            )
        } header: {
            Text("大模型状态")
        } footer: {
            Text("验证会向模型服务发起一次轻量连接检查。")
        }
    }

    private var cloudSpeechSection: some View {
        Section {
            settingsTextField("AppID", text: $speechAppId)

            settingsSecureField("APIKey", text: $speechAPIKey)

            settingsSecureField("APISecret", text: $speechAPISecret)

            settingsTextField("Endpoint", text: $speechEndpoint, keyboardType: .URL)

            settingsTextField("识别语种范围", text: $speechLanguage, placeholder: "留空自动识别，如 zh|en|ja")
        } header: {
            Text("讯飞多语种语音识别")
        } footer: {
            Text("留空时自动识别语种；也可使用 zh、en、ja 等代码限定范围，建议不超过 3 种。")
        }
    }

    private var speechValidationSection: some View {
        Section {
            Button {
                Task {
                    await validateSpeechAccess()
                }
            } label: {
                HStack {
                    Label(isValidatingSpeechAccess ? "验证中..." : speechValidationButtonTitle, systemImage: "waveform")
                    Spacer()
                    if isValidatingSpeechAccess {
                        ProgressView()
                    }
                }
            }
            .disabled(isValidatingSpeechAccess)

            validationStatusRow(
                iconName: speechValidationIconName,
                color: speechValidationColor,
                message: speechValidationMessage
            )
        } header: {
            Text("语音状态")
        }
    }

    private var chatDisplaySection: some View {
        Section {
            settingsTextField("回复语言", text: $responseLocale, placeholder: "zh-CN")

            Toggle("展示问答提示和状态", isOn: $showInputHints)
            Toggle("展示大模型原始返回", isOn: $showRawAIResponse)
        } header: {
            Text("聊天显示")
        } footer: {
            Text("原始返回用于调试；关闭后首页只展示 reply_text。")
        }
    }

    private var personalInfoSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text("长期目标")
                    .foregroundStyle(.primary)
                TextEditor(text: $personalLongTermGoals)
                    .frame(minHeight: 120)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding(.vertical, 4)

            VStack(alignment: .leading, spacing: 8) {
                Text("个人情况")
                    .foregroundStyle(.primary)
                TextEditor(text: $personalProfile)
                    .frame(minHeight: 120)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            .padding(.vertical, 4)
        } header: {
            Text("每日关注依据")
        } footer: {
            Text("首页推荐卡片每天会结合这里的信息、当前待办、昨日日记和日记里的饮食线索生成一次，结果最多 5 条。")
        }
    }

    private var dataSection: some View {
        Section {
            Toggle("优先本地处理", isOn: $offlineFirst)
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "archivebox")
                    .foregroundStyle(Color(hex: 0x5F5F5F))
                    .frame(width: 20)
                Text("聊天记录会永久保存在本机，用于回看和复盘。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("数据")
        }
    }

    private var keyManagementSection: some View {
        Section {
            Button(role: .destructive) {
                llmAPIKey = ""
                llmProfiles = llmProfiles.map { profile in
                    var updated = profile
                    updated.apiKey = ""
                    return updated
                }
                saveLLMProfiles()
                intentLLMAPIKey = ""
                speechAPIKey = ""
                speechAPISecret = ""
            } label: {
                Text("清空所有密钥")
            }
        }
    }

    private func validationStatusRow(iconName: String, color: Color, message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: iconName)
                .foregroundStyle(color)
                .frame(width: 20)

            Text(message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 2)
    }

    private var activeModelSummary: String {
        guard let profile = activeLLMProfile else { return "未配置" }
        let model = profile.model.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.isEmpty ? profile.displayName : "\(profile.displayName) · \(model)"
    }

    private var intentModelSummary: String {
        let model = intentLLMModel.trimmingCharacters(in: .whitespacesAndNewlines)
        return model.isEmpty ? IntentLLMSettings.defaultModel : model
    }

    private var speechSettingsSummary: String {
        "讯飞多语种"
    }

    private var chatDisplaySummary: String {
        var items: [String] = []
        items.append(responseLocale.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "默认语言" : responseLocale)
        if showInputHints {
            items.append("提示开启")
        }
        if showRawAIResponse {
            items.append("原始返回")
        }
        return items.joined(separator: " · ")
    }

    private var personalInfoSummary: String {
        let hasGoals = !personalLongTermGoals.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasProfile = !personalProfile.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        switch (hasGoals, hasProfile) {
        case (true, true):
            return "长期目标与个人情况已填写"
        case (true, false):
            return "已填写长期目标"
        case (false, true):
            return "已填写个人情况"
        case (false, false):
            return "用于每日关注推荐"
        }
    }

    private var dataSettingsSummary: String {
        offlineFirst ? "优先本地处理" : "允许云端能力优先"
    }

    private func settingsTextField(
        _ title: String,
        text: Binding<String>,
        placeholder: String = "",
        keyboardType: UIKeyboardType = .default
    ) -> some View {
        HStack(spacing: 16) {
            Text(title)
                .foregroundStyle(.primary)

            TextField(placeholder, text: text)
                .keyboardType(keyboardType)
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private func settingsSecureField(
        _ title: String,
        text: Binding<String>,
        placeholder: String = ""
    ) -> some View {
        HStack(spacing: 16) {
            Text(title)
                .foregroundStyle(.primary)

            SecureField(placeholder, text: text)
                .multilineTextAlignment(.trailing)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        }
    }

    private var activeLLMProfile: LLMProfile? {
        llmProfiles.first { $0.id == activeLLMProfileID } ?? llmProfiles.first
    }

    private var activeLLMProfileIndex: Int? {
        llmProfiles.firstIndex { $0.id == activeLLMProfileID } ?? llmProfiles.indices.first
    }

    private func profileTextBinding(_ keyPath: WritableKeyPath<LLMProfile, String>) -> Binding<String> {
        Binding(
            get: {
                guard let index = activeLLMProfileIndex else { return "" }
                return llmProfiles[index][keyPath: keyPath]
            },
            set: { value in
                guard let index = activeLLMProfileIndex else { return }
                llmProfiles[index][keyPath: keyPath] = value
                saveLLMProfiles()
                resetLLMValidation()
            }
        )
    }

    private func loadLLMProfiles() {
        llmProfiles = LLMProfileStore.normalizedProfiles(
            profilesJSON: llmProfilesJSON,
            provider: llmProvider,
            apiKey: llmAPIKey,
            model: llmModel,
            baseURL: llmBaseURL,
            prompt: llmPrompt
        )

        if !llmProfiles.contains(where: { $0.id == activeLLMProfileID }) {
            activeLLMProfileID = llmProfiles[0].id
        }
        saveLLMProfiles()
    }

    private func saveLLMProfiles() {
        llmProfilesJSON = LLMProfileStore.encode(llmProfiles)
        syncActiveProfileToLegacySettings()
    }

    private func syncActiveProfileToLegacySettings() {
        guard let profile = activeLLMProfile else { return }
        llmProvider = profile.provider
        llmAPIKey = profile.apiKey
        llmModel = profile.model
        llmBaseURL = profile.baseURL
        llmPrompt = profile.prompt
    }

    private func resetLLMValidation() {
        llmValidationSucceeded = nil
        llmValidationMessage = "尚未验证"
    }

    private func addLLMProfile() {
        let profile = LLMProfile(
            name: "新配置",
            provider: LLMProvider.openAI.rawValue,
            apiKey: "",
            model: "gpt-4.1-mini",
            baseURL: "",
            prompt: ""
        )
        llmProfiles.append(profile)
        activeLLMProfileID = profile.id
        saveLLMProfiles()
        resetLLMValidation()
    }

    private func duplicateActiveLLMProfile() {
        guard var profile = activeLLMProfile else { return }
        profile.id = UUID().uuidString
        profile.name = "\(profile.displayName) 副本"
        llmProfiles.append(profile)
        activeLLMProfileID = profile.id
        saveLLMProfiles()
        resetLLMValidation()
    }

    private func deleteActiveLLMProfile() {
        guard llmProfiles.count > 1,
              let index = activeLLMProfileIndex else { return }
        llmProfiles.remove(at: index)
        activeLLMProfileID = llmProfiles[min(index, llmProfiles.count - 1)].id
        saveLLMProfiles()
        resetLLMValidation()
    }

    private func openPromptEditor() {
        promptDraft = activeLLMProfile?.prompt ?? ""
        isPromptEditorPresented = true
    }

    private func savePromptDraft() {
        guard let index = activeLLMProfileIndex else {
            isPromptEditorPresented = false
            return
        }
        llmProfiles[index].prompt = promptDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        saveLLMProfiles()
        resetLLMValidation()
        isPromptEditorPresented = false
    }

    private var validationIconName: String {
        switch llmValidationSucceeded {
        case true:
            "checkmark.circle.fill"
        case false:
            "xmark.circle.fill"
        case nil:
            "questionmark.circle"
        }
    }

    private var validationColor: Color {
        switch llmValidationSucceeded {
        case true:
            Color(hex: 0x248A3D)
        case false:
            Color(hex: 0xD23B3B)
        case nil:
            Color(hex: 0x9A9A9A)
        }
    }

    private var speechValidationIconName: String {
        switch speechValidationSucceeded {
        case true:
            "checkmark.circle.fill"
        case false:
            "xmark.circle.fill"
        case nil:
            "questionmark.circle"
        }
    }

    private var speechValidationColor: Color {
        switch speechValidationSucceeded {
        case true:
            Color(hex: 0x248A3D)
        case false:
            Color(hex: 0xD23B3B)
        case nil:
            Color(hex: 0x9A9A9A)
        }
    }

    private var speechValidationButtonTitle: String {
        "验证讯飞语音接入"
    }

    @MainActor
    private func validateLLMAccess() async {
        guard let profile = activeLLMProfile else {
            llmValidationSucceeded = false
            llmValidationMessage = "请先新增一套大模型配置。"
            return
        }

        let apiKey = profile.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = profile.model.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !model.isEmpty else {
            llmValidationSucceeded = false
            llmValidationMessage = "请先填写大模型名称。"
            return
        }

        if apiKey.isEmpty {
            llmValidationSucceeded = false
            llmValidationMessage = "请先填写大模型 API Key。"
            return
        }

        guard let url = profile.settings.modelsURL() else {
            llmValidationSucceeded = false
            llmValidationMessage = "请填写有效的 Base URL，例如 https://api.openai.com 或本地服务地址。"
            return
        }

        isValidatingLLMAccess = true
        llmValidationSucceeded = nil
        llmValidationMessage = "正在连接 \(url.host ?? "模型服务")..."
        defer { isValidatingLLMAccess = false }

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = 15
            if !apiKey.isEmpty {
                request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
            }

            CallLogStore.append(
                title: "LLM Validation Request",
                body: CallLogStore.requestDump(request)
            )
            let (data, response) = try await URLSession.shared.data(for: request)
            CallLogStore.append(
                title: "LLM Validation Response",
                body: CallLogStore.responseDump(response, data: data)
            )
            guard let httpResponse = response as? HTTPURLResponse else {
                llmValidationSucceeded = false
                llmValidationMessage = "模型服务没有返回有效 HTTP 响应。"
                return
            }

            if (200..<300).contains(httpResponse.statusCode) {
                llmValidationSucceeded = true
                llmValidationMessage = "接入成功，模型服务已响应。"
            } else if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                llmValidationSucceeded = false
                llmValidationMessage = "接入失败，API Key 或权限不正确。"
            } else {
                llmValidationSucceeded = false
                llmValidationMessage = "接入失败，服务返回 HTTP \(httpResponse.statusCode)。"
            }
        } catch {
            CallLogStore.append(
                title: "LLM Validation Error",
                body: "\(error)"
            )
            llmValidationSucceeded = false
            llmValidationMessage = "接入失败：\(error.localizedDescription)"
        }
    }

    @MainActor
    private func validateSpeechAccess() async {
        let appId = speechAppId.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiKey = speechAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let apiSecret = speechAPISecret.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !appId.isEmpty, !apiKey.isEmpty, !apiSecret.isEmpty else {
            speechValidationSucceeded = false
            speechValidationMessage = "请先填写讯飞 AppID、APIKey 和 APISecret。"
            return
        }

        let endpointString = XFYunSpeechSettings.normalizedEndpoint(speechEndpoint)
        if speechEndpoint != endpointString {
            speechEndpoint = endpointString
        }
        guard let endpoint = URL(string: endpointString) else {
            speechValidationSucceeded = false
            speechValidationMessage = "请填写有效的讯飞 WebSocket Endpoint。"
            return
        }

        isValidatingSpeechAccess = true
        speechValidationSucceeded = nil
        speechValidationMessage = "正在连接 \(endpoint.host ?? "讯飞语音服务")..."
        defer { isValidatingSpeechAccess = false }

        do {
            try await XFYunSpeechValidator.validate(configuration: XFYunSpeechConfiguration(
                appId: appId,
                apiKey: apiKey,
                apiSecret: apiSecret,
                endpoint: endpoint,
                language: speechLanguage
            ))
            speechValidationSucceeded = true
            speechValidationMessage = "接入成功，讯飞语音服务已响应。"
        } catch {
            speechValidationSucceeded = false
            speechValidationMessage = speechValidationErrorMessage(for: error)
        }
    }

    private func speechValidationErrorMessage(for error: Error) -> String {
        if let localized = error as? LocalizedError,
           let message = localized.errorDescription {
            return message
        }
        if let urlError = error as? URLError,
           urlError.code == .badServerResponse {
            return "讯飞语音接入失败，请检查 AppID、APIKey、APISecret 或服务开通状态。"
        }
        return "讯飞语音接入失败：\(error.localizedDescription)"
    }

}

struct CallLogTextView: View {
    @State private var logText = ""
    @State private var copiedLog = false

    var body: some View {
        ScrollView {
            Text(logText)
                .font(.system(.footnote, design: .monospaced))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .textSelection(.enabled)
        }
        .background(Color.white)
        .navigationTitle("调用日志")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            refresh()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack {
                    Button {
                        copyLogText()
                    } label: {
                        Label(copiedLog ? "已复制" : "复制", systemImage: copiedLog ? "checkmark" : "doc.on.doc")
                    }

                    Button("刷新") {
                        refresh()
                    }
                }
            }
        }
    }

    private func refresh() {
        logText = CallLogStore.readToday()
        copiedLog = false
    }

    private func copyLogText() {
        UIPasteboard.general.string = logText
        copiedLog = true
    }
}
