import PhotosUI
import SwiftUI
import SwiftData
import UIKit
import UniformTypeIdentifiers

private extension UIApplication {
    func dismissKeyboard() {
        sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

struct HomeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \TodoItem.sortOrder, order: .reverse) private var todos: [TodoItem]
    @Query(sort: \DiaryEntry.date, order: .reverse) private var diaryEntries: [DiaryEntry]
    @Query(sort: \ChatConversation.updatedAt, order: .reverse) private var conversations: [ChatConversation]
    @Query(sort: \ChatMessage.createdAt, order: .forward) private var chatMessages: [ChatMessage]
    @Query(sort: \Attachment.createdAt, order: .forward) private var attachments: [Attachment]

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
    @AppStorage(AppSettingsKey.responseLocale) private var responseLocale = "zh-CN"
    @AppStorage(AppSettingsKey.chatShowRawAIResponse) private var showRawAIResponse = false
    @AppStorage(AppSettingsKey.chatShowInputHints) private var showInputHints = true
    @AppStorage(AppSettingsKey.personalLongTermGoals) private var personalLongTermGoals = ""
    @AppStorage(AppSettingsKey.personalProfile) private var personalProfile = ""
    @AppStorage(AppSettingsKey.dailyFocusItems) private var dailyFocusItemsJSON = ""
    @AppStorage(AppSettingsKey.dailyFocusDate) private var dailyFocusDate = ""
    @AppStorage(AppSettingsKey.speechAPIKey) private var speechAPIKey = ""
    @AppStorage(AppSettingsKey.speechAppId) private var speechAppId = ""
    @AppStorage(AppSettingsKey.speechAPISecret) private var speechAPISecret = ""
    @AppStorage(AppSettingsKey.speechEndpoint) private var speechEndpoint = XFYunSpeechSettings.defaultEndpoint
    @AppStorage(AppSettingsKey.speechLanguage) private var speechLanguage = XFYunSpeechSettings.defaultLanguage

    @State private var selectedTab: AppTab = .chat
    @State private var message = ""
    @State private var todoQuery = ""
    @State private var isHistoryPresented = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var pendingAttachments: [PendingChatAttachment] = []
    @State private var isCameraPresented = false
    @State private var isPhotoPickerPresented = false
    @State private var isFileImporterPresented = false
    @State private var isSendingMessage = false
    @State private var transientMessages: [ChatDisplayMessage] = []
    @State private var speechRecognizer = XFYunSpeechRecognizer()
    @State private var speechState: SpeechInputState = .idle
    @State private var speechStatusMessage = ""
    @State private var isChatInputEditing = false
    @State private var chatInputResetToken = 0
    @State private var viewedChatDateKey: String?
    @State private var selectedChatImage: ChatImageDetailItem?
    @State private var selectedReference: ChatReferenceWebItem?
    @State private var isGeneratingDailyFocus = false
    @State private var isUserBrowsingChat = false

    private let chatTurnInterval: TimeInterval = 5 * 60

    var body: some View {
        NavigationStack {
            ZStack {
                Color.white.ignoresSafeArea()
                pageContent
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomArea
            }
            .overlay(alignment: .leading) {
                if isHistoryPresented {
                    historyOverlay
                        .transition(.opacity)
                        .zIndex(10)
                }
            }
            .persistentSystemOverlays(.hidden)
            .contentShape(Rectangle())
            .onTapGesture {
                UIApplication.shared.dismissKeyboard()
            }
            .animation(.easeInOut(duration: 0.2), value: isHistoryPresented)
            .onChange(of: selectedPhotoItem) {
                Task {
                    await loadSelectedPhoto()
                }
            }
            .photosPicker(isPresented: $isPhotoPickerPresented, selection: $selectedPhotoItem, matching: .images)
            .sheet(isPresented: $isCameraPresented) {
                CameraImagePicker { image in
                    appendCameraImage(image)
                }
            }
            .fileImporter(
                isPresented: $isFileImporterPresented,
                allowedContentTypes: [.item],
                allowsMultipleSelection: true
            ) { result in
                loadSelectedFiles(result)
            }
            .fullScreenCover(item: $selectedChatImage) { item in
                ChatImageDetailView(item: item)
            }
            .fullScreenCover(item: $selectedReference) { item in
                ChatReferenceWebView(item: item)
            }
            .onAppear {
                XFYunSpeechSettings.migrateLegacyValues()
                scheduleTodoIntentRepair()
                scheduleDailyFocusGenerationIfNeeded()
            }
            .onChange(of: chatMessages.count) {
                scheduleTodoIntentRepair()
            }
            .onChange(of: scenePhase) {
                guard scenePhase != .active else { return }
                cancelSpeechAndReleaseTransientInput()
            }
        }
    }

    private var historyOverlay: some View {
        ZStack(alignment: .leading) {
            Color.black.opacity(0.18)
                .ignoresSafeArea()
                .onTapGesture {
                    isHistoryPresented = false
                }

            HistorySidebar(
                groups: conversationHistoryGroups,
                selectedDateKey: currentViewedChatDateKey,
                onSelect: selectHistoryGroup
            ) {
                isHistoryPresented = false
            }
            .transition(.move(edge: .leading))
        }
        .ignoresSafeArea()
    }

    private var pageContent: some View {
        VStack(spacing: 0) {
            if selectedTab == .chat {
                topBar
            }

            if selectedTab == .chat || selectedTab == .stats {
                Spacer(minLength: 0)
            }

            mainContent

            Spacer(minLength: 0)
        }
    }

    private var topBar: some View {
        HStack {
            Button {
                isHistoryPresented = true
            } label: {
                SettingsGlyph()
                    .frame(width: 18, height: 9)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("菜单")

            Spacer()

            Image("LaboLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 86, height: 36)
                .accessibilityLabel("Labo")

            Spacer()

            NavigationLink {
                SettingsOverviewView()
            } label: {
                Image("Avatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 25, height: 25)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("设置")
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Color.white.ignoresSafeArea(edges: .top))
        .zIndex(1)
    }

    private var mainContent: some View {
        Group {
            switch selectedTab {
            case .chat:
                chatContent
            case .todo:
                TodoInboxView(todos: todos, query: $todoQuery)
            case .journal:
                DiaryFeatureView(entries: diaryEntries)
            case .stats:
                placeholderContent(title: "统计", subtitle: "看见节奏，而不是制造压力")
            }
        }
    }

    private var chatContent: some View {
        Group {
            if shouldShowWelcome {
                VStack {
                    Spacer(minLength: 0)
                    welcomePrompt
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 34)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            ForEach(displayMessages) { chatMessage in
                                ChatBubble(
                                    message: chatMessage,
                                    onOpenImage: { path in
                                        selectedChatImage = ChatImageDetailItem(path: path)
                                    },
                                    onOpenReference: { reference in
                                        selectedReference = ChatReferenceWebItem(reference: reference)
                                    }
                                )
                                .id(chatMessage.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                        .padding(.bottom, 20)
                    }
                    .scrollIndicators(.hidden)
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 8)
                            .onChanged { _ in
                                isUserBrowsingChat = true
                            }
                    )
                    .onAppear {
                        scrollToLatestMessage(with: proxy, animated: false, force: true)
                    }
                    .onChange(of: selectedTab) {
                        guard selectedTab == .chat else { return }
                        isUserBrowsingChat = false
                        scrollToLatestMessage(with: proxy, animated: false, force: true)
                    }
                    .onChange(of: displayMessages.count) {
                        scrollToLatestMessage(with: proxy, animated: true)
                    }
                    .onChange(of: displayMessagesContentSignature) {
                        scrollToLatestMessage(with: proxy, animated: true)
                    }
                }
            }
        }
    }

    private var welcomePrompt: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Hi，Cruise")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.bottom, 12)

            Text("今天发生了什么")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(hex: 0x6B6B6B))
                .padding(.bottom, 30)

            dailyFocusRecommendations
                .padding(.horizontal, -6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var dailyFocusRecommendations: some View {
        let items = DailyFocusStore.loadItems(dailyFocusItemsJSON)

        return VStack(alignment: .leading, spacing: 12) {
            if items.isEmpty {
                FlowLayout(horizontalSpacing: 13, verticalSpacing: 13) {
                    TipButton(title: isGeneratingDailyFocus ? "正在生成今日关注" : "今天的重点是什么") {
                        sendRecommendedPrompt("今天的重点是什么")
                    }
                    TipButton(title: "明天下午提醒我整理销售数据") {
                        sendRecommendedPrompt("明天下午提醒我整理销售数据")
                    }
                    TipButton(title: "总结一下这张图片") {
                        sendRecommendedPrompt("总结一下这张图片")
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("今日关注")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x6B6B6B))

                    ForEach(items) { item in
                        Button {
                            sendRecommendedPrompt(item.title)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color(hex: 0x2F2F2F))
                                    .fixedSize(horizontal: false, vertical: true)

                                if !item.reason.isEmpty {
                                    Text(item.reason)
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color(hex: 0x777777))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Color(hex: 0xF5F5F5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func placeholderContent(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.black)

            Text(subtitle)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(hex: 0x6B6B6B))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 34)
    }

    private var bottomArea: some View {
        let isEditingInput = isChatInputEditing

        return VStack(spacing: isEditingInput ? 0 : 15) {
            switch selectedTab {
            case .chat:
                InputBar(
                    text: $message,
                    attachments: pendingAttachments,
                    placeholder: "今天发生了什么",
                    leadingAccessibilityLabel: "上传附件",
                    trailingAccessibilityLabel: "发送",
                    trailingTitle: "发送",
                    isSending: isSendingMessage,
                    speechState: speechState,
                    speechStatusMessage: speechStatusMessage,
                    showInputHints: showInputHints,
                    isExternalTextEditing: $isChatInputEditing,
                    resetToken: chatInputResetToken,
                    onSelectAttachmentSource: { source in
                        presentAttachmentSource(source)
                    },
                    onStartSpeech: {
                        startSpeechInput()
                    },
                    onStopSpeech: {
                        stopSpeechInput()
                    },
                    onRemoveAttachment: { id in
                        pendingAttachments.removeAll { $0.id == id }
                    }
                ) {
                    sendChatMessage()
                }
                .padding(.horizontal, 15)

            case .todo:
                EmptyView()

            case .journal:
                EmptyView()

            case .stats:
                EmptyView()
            }

            if !isEditingInput {
                HStack(spacing: 0) {
                    ForEach(AppTab.allCases) { tab in
                        TabItem(tab: tab, isSelected: selectedTab == tab) {
                            selectedTab = tab
                            if tab == .chat {
                                viewedChatDateKey = nil
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.horizontal, 22)
            }
        }
        .padding(.top, isEditingInput ? 8 : 15)
        .padding(.bottom, isEditingInput ? 8 : 0)
        .background(Color.white)
    }

    private func startSpeechInput() {
        guard !isSendingMessage else { return }
        guard speechState == .idle else { return }
        startCloudSpeechInput()
    }

    private func startCloudSpeechInput() {
        guard let endpoint = speechRecognitionEndpoint() else {
            speechState = .idle
            speechStatusMessage = "语音识别地址无效。"
            return
        }

        speechState = .recording
        speechStatusMessage = "正在听..."
        speechRecognizer.onUpdate = { update in
            Task { @MainActor in
                message = update.text
                speechStatusMessage = update.isFinal ? "识别完成" : "正在识别：\(update.text)"
            }
        }
        speechRecognizer.onFinish = { text in
            Task { @MainActor in
                submitRecognizedSpeech(text)
            }
        }
        speechRecognizer.onError = { error in
            Task { @MainActor in
                speechState = .idle
                speechStatusMessage = speechErrorMessage(for: error)
            }
        }

        let configuration = XFYunSpeechConfiguration(
            appId: speechAppId,
            apiKey: speechAPIKey,
            apiSecret: speechAPISecret,
            endpoint: endpoint,
            language: speechLanguage
        )

        Task {
            do {
                try await speechRecognizer.start(configuration: configuration)
            } catch {
                await MainActor.run {
                    speechState = .idle
                    speechStatusMessage = speechErrorMessage(for: error)
                }
            }
        }
    }

    private func stopSpeechInput() {
        guard speechState == .recording else { return }
        speechState = .recognizing
        speechStatusMessage = "正在识别..."
        speechRecognizer.stop()
    }

    private func cancelSpeechAndReleaseTransientInput() {
        speechRecognizer.cancel()
        speechState = .idle
        speechStatusMessage = ""
        pendingAttachments.removeAll(keepingCapacity: false)
        selectedPhotoItem = nil
        isPhotoPickerPresented = false
        isCameraPresented = false
        isFileImporterPresented = false
        isChatInputEditing = false
        chatInputResetToken += 1
    }

    @MainActor
    private func submitRecognizedSpeech(_ text: String) {
        let recognizedText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        message = recognizedText
        speechState = .idle
        speechStatusMessage = recognizedText.isEmpty ? "" : "识别完成"
        guard !recognizedText.isEmpty else { return }
        sendChatMessage()
    }

    private func speechRecognitionEndpoint() -> URL? {
        let normalized = XFYunSpeechSettings.normalizedEndpoint(speechEndpoint)
        if speechEndpoint != normalized {
            speechEndpoint = normalized
        }
        return URL(string: normalized)
    }

    private func speechErrorMessage(for error: Error) -> String {
        if let urlError = error as? URLError,
           urlError.code == .badServerResponse {
            return "讯飞语音识别握手失败。请确认 AppID、APIKey、APISecret 正确，且账号已开通实时语音转写大模型。"
        }
        if let localized = error as? LocalizedError,
           let message = localized.errorDescription {
            return message
        }
        return "语音识别失败：\(error.localizedDescription)"
    }

    private var todayConversation: ChatConversation? {
        conversations.first { Calendar.current.isDateInToday($0.createdAt) }
    }

    private var todaysMessages: [ChatMessage] {
        guard let todayConversation else { return [] }
        return chatMessages.filter { $0.conversationId == todayConversation.id }
    }

    private var currentViewedChatDateKey: String {
        viewedChatDateKey ?? ChatDateFormatters.storage.string(from: Date())
    }

    private var viewedConversation: ChatConversation? {
        conversations.first {
            ChatDateFormatters.storage.string(from: $0.createdAt) == currentViewedChatDateKey
        }
    }

    private var viewedMessages: [ChatMessage] {
        guard let viewedConversation else { return [] }
        return chatMessages.filter { $0.conversationId == viewedConversation.id }
    }

    private var displayMessages: [ChatDisplayMessage] {
        let persisted = viewedMessages.map {
            ChatDisplayMessage(
                id: $0.id,
                role: $0.role,
                content: $0.content,
                attachments: chatAttachments(for: $0.id),
                dateKey: currentViewedChatDateKey,
                createdAt: $0.createdAt
            )
        }
        let persistedIds = Set(persisted.map(\.id))
        let combined = persisted + transientMessages.filter {
            !persistedIds.contains($0.id) && $0.dateKey == currentViewedChatDateKey
        }
        return displayMessagesWithTurnTimestamps(from: combined)
    }

    private var displayMessagesContentSignature: String {
        displayMessages
            .map { "\($0.id)|\($0.content)|\($0.attachments.map(\.path).joined(separator: ","))|\($0.showsTimestamp)" }
            .joined(separator: "\n")
    }

    private var shouldShowWelcome: Bool {
        currentViewedChatDateKey == ChatDateFormatters.storage.string(from: Date())
            && !viewedMessages.contains { $0.role == "user" }
            && !transientMessages.contains {
                $0.role == "user" && $0.dateKey == currentViewedChatDateKey
            }
    }

    private func scrollToLatestMessage(with proxy: ScrollViewProxy, animated: Bool, force: Bool = false) {
        guard force || !isUserBrowsingChat else { return }
        guard let lastMessage = displayMessages.last else { return }

        let scroll = {
            proxy.scrollTo(lastMessage.id, anchor: .bottom)
        }

        DispatchQueue.main.async {
            if animated {
                withAnimation(.easeOut(duration: 0.2)) {
                    scroll()
                }
            } else {
                scroll()
            }
        }
    }

    private var conversationHistoryGroups: [ConversationHistoryGroup] {
        conversations
            .filter { conversation in
                chatMessages.contains {
                    $0.conversationId == conversation.id && $0.role == "user"
                }
            }
            .map { conversation in
                ConversationHistoryGroup(
                    date: conversation.createdAt,
                    turnCount: chatMessages.filter {
                        $0.conversationId == conversation.id && $0.role == "user"
                    }.count
                )
            }
            .sorted { $0.date > $1.date }
    }

    private func selectHistoryGroup(_ group: ConversationHistoryGroup) {
        viewedChatDateKey = group.id
        selectedTab = .chat
        isHistoryPresented = false
    }

    private func chatAttachments(for messageId: String) -> [ChatMessageAttachment] {
        attachments
            .filter { $0.ownerType == "chatMessage" && $0.ownerId == messageId }
            .map { ChatMessageAttachment(path: $0.localPath, mimeType: $0.mimeType) }
    }

    private func imagePaths(for messageId: String) -> [String] {
        chatAttachments(for: messageId)
            .filter(\.isImage)
            .map(\.path)
    }

    @MainActor
    private func repairUnconsumedTodoIntentMessages() {
        var didChange = false

        for assistantMessage in chatMessages where assistantMessage.role == "assistant" {
            guard let result = decodeIntentResult(from: assistantMessage.content) else {
                continue
            }

            if result.intent == "create_todo",
               (result.confidence ?? 0) >= AIIntentClassifier.todoConfidenceThreshold,
               let todo = result.todo,
               !todo.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let sourceMessage = sourceUserMessage(before: assistantMessage) ?? todo.sourceMessage ?? ""
                let alreadyCreated = todos.contains {
                    $0.deletedAt == nil
                        && $0.title == todo.title
                }

                if !alreadyCreated, createTodo(from: todo, sourceMessage: sourceMessage) {
                    didChange = true
                }
            }

            let replyText = (result.replyText ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let fallbackTitle = result.todo?.title.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let replacement = replyText.isEmpty && result.intent == "create_todo" && !fallbackTitle.isEmpty
                ? "已帮你新增待办：\(fallbackTitle)"
                : replyText
            guard !replacement.isEmpty else { continue }
            if assistantMessage.content != replacement {
                assistantMessage.content = replacement
                assistantMessage.updatedAt = Date()
                didChange = true
            }
        }

        if didChange {
            try? modelContext.save()
        }
    }

    @MainActor
    private func scheduleTodoIntentRepair() {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 300_000_000)
            repairUnconsumedTodoIntentMessages()
        }
    }

    private func sourceUserMessage(before assistantMessage: ChatMessage) -> String? {
        chatMessages
            .filter {
                $0.conversationId == assistantMessage.conversationId
                    && $0.role == "user"
                    && $0.createdAt <= assistantMessage.createdAt
            }
            .max { $0.createdAt < $1.createdAt }?
            .content
    }

    @MainActor
    private func loadSelectedPhoto() async {
        guard let selectedPhotoItem else { return }
        guard let data = try? await selectedPhotoItem.loadTransferable(type: Data.self),
              let prepared = ChatAttachmentStore.prepareImageData(data),
              let preview = ChatAttachmentStore.thumbnailImage(from: prepared.thumbnailData) else {
            return
        }

        pendingAttachments.append(PendingChatAttachment(
            kind: .image(preview),
            data: prepared.fullSizeData,
            filename: "photo.jpg",
            mimeType: "image/jpeg"
        ))
        self.selectedPhotoItem = nil
    }

    private func presentAttachmentSource(_ source: ChatAttachmentSource) {
        guard !isSendingMessage else { return }

        switch source {
        case .camera:
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                isCameraPresented = true
            } else {
                speechStatusMessage = "当前设备不支持拍照。"
            }
        case .photoLibrary:
            selectedPhotoItem = nil
            isPhotoPickerPresented = true
        case .file:
            isFileImporterPresented = true
        }
    }

    private func appendCameraImage(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.88),
              let prepared = ChatAttachmentStore.prepareImageData(data),
              let preview = ChatAttachmentStore.thumbnailImage(from: prepared.thumbnailData) else { return }
        pendingAttachments.append(PendingChatAttachment(
            kind: .image(preview),
            data: prepared.fullSizeData,
            filename: "camera.jpg",
            mimeType: "image/jpeg"
        ))
    }

    private func loadSelectedFiles(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else { return }

        for url in urls {
            let canAccess = url.startAccessingSecurityScopedResource()
            defer {
                if canAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }

            guard let data = try? Data(contentsOf: url), !data.isEmpty else {
                continue
            }

            if UIImage(data: data) != nil,
               let prepared = ChatAttachmentStore.prepareImageData(data),
               let preview = ChatAttachmentStore.thumbnailImage(from: prepared.thumbnailData) {
                pendingAttachments.append(PendingChatAttachment(
                    kind: .image(preview),
                    data: prepared.fullSizeData,
                    filename: url.lastPathComponent.isEmpty ? "image.jpg" : url.lastPathComponent,
                    mimeType: "image/jpeg"
                ))
            } else {
                pendingAttachments.append(PendingChatAttachment(
                    kind: .file,
                    data: data,
                    filename: url.lastPathComponent.isEmpty ? "attachment" : url.lastPathComponent,
                    mimeType: ChatAttachmentStore.mimeType(for: url)
                ))
            }
        }
    }

    private func sendChatMessage() {
        if speechState == .recording {
            stopSpeechInput()
            return
        }

        let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let attachmentsToSend = pendingAttachments
        guard !text.isEmpty || !attachmentsToSend.isEmpty, !isSendingMessage else { return }

        isUserBrowsingChat = false
        isSendingMessage = true
        let conversation = conversationForToday()
        let now = Date()
        let transientDateKey = currentViewedChatDateKey
        let userMessage = ChatMessage(
            conversationId: conversation.id,
            role: "user",
            content: text,
            createdAt: now,
            updatedAt: now
        )
        modelContext.insert(userMessage)
        let pendingReply = insertAssistantReply("正在识别意图...", in: conversation, status: "sending")

        transientMessages.append(ChatDisplayMessage(
            id: userMessage.id,
            role: "user",
            content: text,
            attachments: [],
            dateKey: transientDateKey,
            createdAt: now
        ))
        transientMessages.append(ChatDisplayMessage(
            id: pendingReply.id,
            role: "assistant",
            content: pendingReply.content,
            attachments: [],
            dateKey: transientDateKey,
            createdAt: pendingReply.createdAt
        ))

        var userImagePaths: [String] = []
        var savedAttachments: [ChatMessageAttachment] = []
        for attachment in attachmentsToSend {
            let path: String?
            if attachment.isImage {
                path = try? ChatAttachmentStore.saveImageData(attachment.data)
            } else {
                path = try? ChatAttachmentStore.saveFileData(attachment.data, suggestedName: attachment.filename)
            }

            guard let path else { continue }

            if attachment.isImage {
                userImagePaths.append(path)
            }
            savedAttachments.append(ChatMessageAttachment(path: path, mimeType: attachment.mimeType))
            modelContext.insert(Attachment(
                ownerType: "chatMessage",
                ownerId: userMessage.id,
                localPath: path,
                mimeType: attachment.mimeType,
                createdAt: now
            ))
        }
        if !savedAttachments.isEmpty {
            updateTransientMessage(userMessage.id, content: text, attachments: savedAttachments)
        }

        conversation.lastMessageAt = now
        conversation.updatedAt = now
        message = ""
        pendingAttachments = []
        selectedPhotoItem = nil
        isChatInputEditing = false
        chatInputResetToken += 1
        UIApplication.shared.dismissKeyboard()

        let history = aiHistoryMessages(for: conversation.id, appending: userMessage, imagePaths: userImagePaths)
        do {
            try modelContext.save()
        } catch {
            updateTransientMessage(pendingReply.id, content: "消息保存失败：\(error.localizedDescription)")
            isSendingMessage = false
            return
        }
        Task {
            await handleAIIntentAndReply(
                pendingReply: pendingReply,
                conversationId: conversation.id,
                userInput: text,
                history: history
            )
            isSendingMessage = false
        }
    }

    private func sendRecommendedPrompt(_ prompt: String) {
        guard !isSendingMessage else { return }
        message = prompt
        sendChatMessage()
    }

    @MainActor
    private func scheduleDailyFocusGenerationIfNeeded() {
        let todayKey = DiaryStore.dateString(from: Date())
        guard dailyFocusDate != todayKey, !isGeneratingDailyFocus else { return }

        let hasPersonalInfo = !personalLongTermGoals.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !personalProfile.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasContext = hasPersonalInfo || !activeTodoSummaries.isEmpty || !yesterdayDiaryText.isEmpty
        guard hasContext else {
            dailyFocusDate = todayKey
            dailyFocusItemsJSON = "[]"
            return
        }

        isGeneratingDailyFocus = true
        let input = DailyFocusInput(
            longTermGoals: personalLongTermGoals,
            personalProfile: personalProfile,
            todos: activeTodoSummaries,
            yesterdayDiary: yesterdayDiaryText,
            yesterdayFood: yesterdayFoodText,
            locale: responseLocale
        )

        Task {
            defer {
                Task { @MainActor in
                    isGeneratingDailyFocus = false
                }
            }

            do {
                let client = try activeLLMProfile.settings.makeChatClient()
                let items = try await DailyFocusService(client: client).generate(input: input)
                await MainActor.run {
                    dailyFocusItemsJSON = DailyFocusStore.encode(items)
                    dailyFocusDate = todayKey
                }
            } catch {
                CallLogStore.append(
                    title: "DailyFocusService Error",
                    body: "\(error)"
                )
                await MainActor.run {
                    dailyFocusDate = todayKey
                    if dailyFocusItemsJSON.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        dailyFocusItemsJSON = "[]"
                    }
                }
            }
        }
    }

    private var activeTodoSummaries: [String] {
        todos
            .filter { !$0.isPlaceholder && !$0.isCompleted && $0.deletedAt == nil }
            .sorted { $0.sortOrder > $1.sortOrder }
            .prefix(20)
            .map { todo in
                var parts = [todo.title.trimmingCharacters(in: .whitespacesAndNewlines)]
                let note = todo.note.trimmingCharacters(in: .whitespacesAndNewlines)
                if !note.isEmpty {
                    parts.append("说明：\(note)")
                }
                if let dueText = todo.dueText?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !dueText.isEmpty {
                    parts.append("时间：\(dueText)")
                }
                if let priority = todo.priority?.trimmingCharacters(in: .whitespacesAndNewlines),
                   !priority.isEmpty {
                    parts.append("优先级：\(priority)")
                }
                return "- \(parts.joined(separator: "；"))"
            }
    }

    private var yesterdayDiaryText: String {
        let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        let key = DiaryStore.dateString(from: yesterday)
        return diaryEntries
            .filter { $0.deletedAt == nil && $0.date == key }
            .sorted { $0.createdAt < $1.createdAt }
            .map { entry in
                let title = entry.title.trimmingCharacters(in: .whitespacesAndNewlines)
                let content = entry.content.trimmingCharacters(in: .whitespacesAndNewlines)
                return [title, content].filter { !$0.isEmpty }.joined(separator: "\n")
            }
            .joined(separator: "\n\n")
    }

    private var yesterdayFoodText: String {
        let keywords = ["吃", "早餐", "午餐", "晚餐", "夜宵", "饭", "菜", "肉", "鱼", "面", "粉", "米", "粥", "蛋", "奶", "咖啡", "茶", "水果", "甜", "辣", "酒", "饮料"]
        return yesterdayDiaryText
            .split(whereSeparator: \.isNewline)
            .map(String.init)
            .filter { line in
                keywords.contains { line.localizedCaseInsensitiveContains($0) }
            }
            .joined(separator: "\n")
    }

    @discardableResult
    private func insertAssistantReply(_ content: String, in conversation: ChatConversation, status: String = "sent") -> ChatMessage {
        let reply = ChatMessage(
            conversationId: conversation.id,
            role: "assistant",
            content: content,
            status: status,
            createdAt: Date(),
            updatedAt: Date()
        )
        modelContext.insert(reply)
        conversation.lastMessageAt = reply.createdAt
        conversation.updatedAt = reply.createdAt
        return reply
    }

    private func aiHistoryMessages(
        for conversationId: String,
        appending userMessage: ChatMessage,
        imagePaths userMessageImagePaths: [String]
    ) -> [AIChatMessage] {
        let persisted = chatMessages
            .filter {
                $0.conversationId == conversationId
                    && $0.status != "sending"
                    && $0.id != userMessage.id
            }
        let currentTurn = messagesForCurrentTurn(
            from: persisted + [userMessage],
            endingAt: userMessage.createdAt
        )
        return currentTurn
            .map {
                AIChatMessage(
                    role: $0.role,
                    content: $0.content,
                    imagePaths: $0.id == userMessage.id ? userMessageImagePaths : imagePaths(for: $0.id)
                )
            }
    }

    private func displayMessagesWithTurnTimestamps(from messages: [ChatDisplayMessage]) -> [ChatDisplayMessage] {
        let sorted = messages.sorted { $0.createdAt < $1.createdAt }
        guard !sorted.isEmpty else { return [] }

        return sorted.enumerated().map { offset, message in
            var displayMessage = message
            if offset > 0, message.role == "user" {
                let previousMessage = sorted[offset - 1]
                let gap = message.createdAt.timeIntervalSince(previousMessage.createdAt)
                if gap > chatTurnInterval {
                    displayMessage.showsTimestamp = true
                    displayMessage.timestampText = ChatDateFormatters.turnTimestamp.string(from: message.createdAt)
                }
            }
            return displayMessage
        }
    }

    private func messagesForCurrentTurn(from messages: [ChatMessage], endingAt date: Date) -> [ChatMessage] {
        let sorted = messages
            .filter { $0.createdAt <= date }
            .sorted { $0.createdAt < $1.createdAt }
        guard !sorted.isEmpty else { return [] }

        var startIndex = sorted.startIndex
        var index = sorted.index(before: sorted.endIndex)
        while index > sorted.startIndex {
            let previousIndex = sorted.index(before: index)
            let gap = sorted[index].createdAt.timeIntervalSince(sorted[previousIndex].createdAt)
            if sorted[index].role == "user", gap > chatTurnInterval {
                startIndex = index
                break
            }
            index = previousIndex
        }

        return Array(sorted[startIndex...])
    }

    @MainActor
    private func handleAIIntentAndReply(
        pendingReply: ChatMessage,
        conversationId: String,
        userInput: String,
        history: [AIChatMessage]
    ) async {
        await ChatService(
            modelContext: modelContext,
            todos: todos,
            llmSettings: activeLLMProfile.settings,
            intentLLMSettings: IntentLLMSettings(
                apiKey: intentLLMAPIKey,
                model: intentLLMModel,
                baseURL: intentLLMBaseURL
            ),
            chatSettings: ChatSettings(
                responseLocale: responseLocale,
                showRawAIResponse: showRawAIResponse
            ),
            updateTransientMessage: { id, content, imagePaths in
                updateTransientMessage(
                    id,
                    content: content,
                    attachments: imagePaths?.map { ChatMessageAttachment(path: $0, mimeType: "image/jpeg") }
                )
            },
            updateConversation: { conversationId, date in
                updateConversation(conversationId, date: date)
            }
        ).handleAIIntentAndReply(
            pendingReply: pendingReply,
            conversationId: conversationId,
            userInput: userInput,
            history: history
        )
    }

    private var activeLLMProfile: LLMProfile {
        LLMProfileStore.activeProfile(
            profilesJSON: llmProfilesJSON,
            activeProfileID: activeLLMProfileID,
            provider: llmProvider,
            apiKey: llmAPIKey,
            model: llmModel,
            baseURL: llmBaseURL,
            prompt: llmPrompt
        )
    }

    private func updateTransientMessage(_ id: String, content: String, attachments: [ChatMessageAttachment]? = nil) {
        guard let index = transientMessages.firstIndex(where: { $0.id == id }) else { return }
        transientMessages[index].content = content
        if let attachments {
            transientMessages[index].attachments = attachments
        }
    }

    private func conversationForToday() -> ChatConversation {
        if let todayConversation {
            return todayConversation
        }

        let today = Date()
        let conversation = ChatConversation(
            title: ChatDateFormatters.storage.string(from: today),
            createdAt: today,
            updatedAt: today
        )
        modelContext.insert(conversation)
        return conversation
    }

    private func createTodo(from todo: AITodoPayload, sourceMessage: String) -> Bool {
        TodoService.create(
            from: todo,
            sourceMessage: sourceMessage,
            todos: todos,
            modelContext: modelContext
        )
    }

    private func updateConversation(_ conversationId: String, date: Date) {
        if let conversation = conversations.first(where: { $0.id == conversationId }) {
            conversation.lastMessageAt = date
            conversation.updatedAt = date
        }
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
}
