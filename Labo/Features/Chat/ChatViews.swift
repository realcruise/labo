import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import WebKit

enum ChatAttachmentSource {
    case camera
    case photoLibrary
    case file
}

struct PendingChatAttachment: Identifiable, Equatable {
    enum Kind: Equatable {
        case image(UIImage)
        case file
    }

    let id = UUID()
    var kind: Kind
    var data: Data
    var filename: String
    var mimeType: String

    var isImage: Bool {
        if case .image = kind {
            return true
        }
        return false
    }
}

struct ChatMessageAttachment: Identifiable, Equatable {
    let path: String
    let mimeType: String

    var id: String {
        path
    }

    var isImage: Bool {
        mimeType.hasPrefix("image/")
    }
}

struct TipButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Color(hex: 0x515056))
                .lineLimit(1)
                .padding(.horizontal, 18)
                .frame(height: 38)
                .background(Color(hex: 0xF5F5F5), in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct ChatDisplayMessage: Identifiable, Equatable {
    let id: String
    let role: String
    var content: String
    var attachments: [ChatMessageAttachment]
    let dateKey: String
    let createdAt: Date
    var showsTimestamp = false
    var timestampText = ""

    var imagePaths: [String] {
        attachments.filter(\.isImage).map(\.path)
    }
}

struct ChatImageDetailItem: Identifiable, Equatable {
    let path: String

    var id: String {
        path
    }
}

struct ChatReferenceWebItem: Identifiable, Equatable {
    let reference: ChatReferenceLink

    var id: String {
        reference.id
    }
}

struct ChatReferenceLink: Identifiable, Equatable {
    let title: String
    let url: URL

    var id: String {
        url.absoluteString
    }

    var host: String {
        url.host(percentEncoded: false) ?? url.host ?? url.absoluteString
    }
}

struct ChatReferenceWebView: View {
    @Environment(\.dismiss) private var dismiss

    let item: ChatReferenceWebItem

    var body: some View {
        NavigationStack {
            WebPageView(url: item.reference.url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle(item.reference.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("关闭") {
                            dismiss()
                        }
                    }
                }
        }
    }
}

struct WebPageView: UIViewRepresentable {
    let url: URL

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.allowsBackForwardNavigationGestures = true
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        guard webView.url != url else { return }
        webView.load(URLRequest(url: url))
    }
}

struct ChatBubble: View {
    let message: ChatDisplayMessage
    let onOpenImage: (String) -> Void
    let onOpenReference: (ChatReferenceLink) -> Void

    private var isUser: Bool {
        message.role == "user"
    }

    private var references: [ChatReferenceLink] {
        isUser ? [] : ChatReferenceExtractor.references(from: message.content)
    }

    private var displayContent: String {
        let content = ChatReferenceExtractor.contentWithoutReferenceOnlyLines(message.content, references: references)
        return isUser ? content : normalizeAssistantText(content)
    }

    var body: some View {
        VStack(spacing: 8) {
            if message.showsTimestamp {
                Text(message.timestampText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0x9A9A9A))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(hex: 0xF3F3F3), in: Capsule())
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            HStack {
                if isUser {
                    Spacer(minLength: 44)
                }

                VStack(alignment: isUser ? .trailing : .leading, spacing: 8) {
                    ForEach(message.attachments) { attachment in
                        ChatAttachmentBubble(
                            attachment: attachment,
                            onOpenImage: onOpenImage
                        )
                    }

                    if !displayContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !references.isEmpty {
                        VStack(alignment: .leading, spacing: references.isEmpty ? 0 : 14) {
                            if !references.isEmpty {
                                ChatReferenceList(
                                    references: references,
                                    onOpen: onOpenReference
                                )
                            }

                            if !displayContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                ChatMessageText(
                                    content: displayContent,
                                    rendersMarkdown: !isUser,
                                    explicitLineSpacing: isUser ? 2 : 7
                                )
                                    .font(.system(size: 16))
                                    .lineSpacing(isUser ? 2 : 7)
                                    .foregroundStyle(isUser ? .white : .black)
                                    .tint(isUser ? .white : Color(hex: 0x246BFE))
                            }
                        }
                            .frame(maxWidth: isUser ? nil : .infinity, alignment: isUser ? .trailing : .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(
                                isUser ? Color.black : Color(hex: 0xF2F2F2),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                    }
                }
                .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
            }
        }
    }
}

struct ChatReferenceList: View {
    let references: [ChatReferenceLink]
    let onOpen: (ChatReferenceLink) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(spacing: 6) {
                Text("参考 \(references.count) 篇资料")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color(hex: 0x6B6B6B))

                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x777777))
            }

            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(references.enumerated()), id: \.element.id) { index, reference in
                    Button {
                        onOpen(reference)
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1).")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(Color(hex: 0x2F6FB7))
                                .frame(width: 24, alignment: .leading)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(reference.title)
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(Color(hex: 0x2F6FB7))
                                    .lineLimit(1)

                                Text(reference.host)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(hex: 0x8A8A8A))
                                    .lineLimit(1)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum ChatReferenceExtractor {
    static func references(from content: String) -> [ChatReferenceLink] {
        var results: [ChatReferenceLink] = []
        var seen = Set<String>()

        for match in markdownLinkMatches(in: content) {
            append(title: match.title, urlString: match.urlString, to: &results, seen: &seen)
        }

        for urlString in bareURLMatches(in: content) {
            append(title: "", urlString: urlString, to: &results, seen: &seen)
        }

        return results
    }

    static func contentWithoutReferenceOnlyLines(_ content: String, references: [ChatReferenceLink]) -> String {
        guard !references.isEmpty else { return content }
        let referenceURLs = Set(references.map { $0.url.absoluteString })

        return content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
            .filter { line in
                !isReferenceOnlyLine(line, referenceURLs: referenceURLs)
            }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func append(
        title: String,
        urlString: String,
        to results: inout [ChatReferenceLink],
        seen: inout Set<String>
    ) {
        guard let url = normalizedURL(from: urlString) else { return }
        let key = url.absoluteString
        guard !seen.contains(key) else { return }
        seen.insert(key)

        let cleanedTitle = title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"'“”‘’"))
        results.append(ChatReferenceLink(
            title: cleanedTitle.isEmpty ? fallbackTitle(for: url) : cleanedTitle,
            url: url
        ))
    }

    private static func markdownLinkMatches(in content: String) -> [(title: String, urlString: String)] {
        let pattern = #"\[([^\]\n]+)\]\((https?://[^\s\)]+)\)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsContent = content as NSString
        return regex.matches(in: content, range: NSRange(location: 0, length: nsContent.length)).compactMap { match in
            guard match.numberOfRanges >= 3 else { return nil }
            return (
                nsContent.substring(with: match.range(at: 1)),
                nsContent.substring(with: match.range(at: 2))
            )
        }
    }

    private static func bareURLMatches(in content: String) -> [String] {
        let pattern = #"https?://[^\s\]\)>"'，。；、]+(?:[^\s\]\)>"'，。；、.,;:!?])?"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let nsContent = content as NSString
        return regex.matches(in: content, range: NSRange(location: 0, length: nsContent.length)).map {
            nsContent.substring(with: $0.range)
        }
    }

    private static func isReferenceOnlyLine(_ line: String, referenceURLs: Set<String>) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        guard let urlString = bareURLMatches(in: trimmed).first,
              let url = normalizedURL(from: urlString),
              referenceURLs.contains(url.absoluteString) else {
            return false
        }

        let withoutMarkdownLinks = trimmed.replacingOccurrences(
            of: #"\[([^\]\n]+)\]\((https?://[^\s\)]+)\)"#,
            with: "",
            options: .regularExpression
        )
        let withoutURL = withoutMarkdownLinks.replacingOccurrences(of: urlString, with: "")
        let residue = withoutURL.trimmingCharacters(in: CharacterSet(charactersIn: " \t-_*#0123456789.、)）:：[]【】"))
        return residue.isEmpty
    }

    private static func normalizedURL(from urlString: String) -> URL? {
        let trimmed = urlString.trimmingCharacters(in: CharacterSet(charactersIn: " \n\t\r.,;:!?，。；：！？）)】]"))
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }

    private static func fallbackTitle(for url: URL) -> String {
        let pathTitle = url.deletingPathExtension().lastPathComponent
        if !pathTitle.isEmpty, pathTitle != "/" {
            return pathTitle.removingPercentEncoding ?? pathTitle
        }
        return url.host(percentEncoded: false) ?? url.host ?? url.absoluteString
    }
}

struct ChatAttachmentBubble: View {
    let attachment: ChatMessageAttachment
    let onOpenImage: (String) -> Void

    var body: some View {
        if attachment.isImage,
           let image = UIImage(contentsOfFile: ChatAttachmentStore.thumbnailURL(for: attachment.path).path) {
            Button {
                onOpenImage(attachment.path)
            } label: {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 168, height: 126)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("查看图片详情")
        } else {
            HStack(spacing: 10) {
                Image(systemName: "doc.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x5B5B5B))
                    .frame(width: 32, height: 32)
                    .background(Color(hex: 0xEFEFEF), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(ChatAttachmentStore.displayName(for: attachment.path))
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.black)
                        .lineLimit(1)

                    Text(attachment.mimeType)
                        .font(.system(size: 11))
                        .foregroundStyle(Color(hex: 0x777777))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: 220, alignment: .leading)
            .background(Color(hex: 0xF2F2F2), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}

struct ChatMessageText: View {
    let content: String
    let rendersMarkdown: Bool
    let explicitLineSpacing: CGFloat

    var body: some View {
        if rendersMarkdown {
            markdownLines
        } else {
            Text(content)
        }
    }

    private var markdownLines: some View {
        VStack(alignment: .leading, spacing: explicitLineSpacing) {
            ForEach(Array(contentLines.enumerated()), id: \.offset) { _, line in
                if line.isEmpty {
                    Text(" ")
                } else if let attributedLine = attributedLine(from: line) {
                    Text(attributedLine)
                } else {
                    Text(line)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var contentLines: [String] {
        content
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
    }

    private func attributedLine(from line: String) -> AttributedString? {
        try? AttributedString(
            markdown: line,
            options: AttributedString.MarkdownParsingOptions(
                interpretedSyntax: .inlineOnlyPreservingWhitespace
            )
        )
    }
}

struct ChatImageDetailView: View {
    @Environment(\.dismiss) private var dismiss

    let item: ChatImageDetailItem

    private var image: UIImage? {
        UIImage(contentsOfFile: ChatAttachmentStore.imageURL(for: item.path).path)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()

            if let image {
                ScrollView([.horizontal, .vertical]) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: UIScreen.main.bounds.width, maxHeight: UIScreen.main.bounds.height)
                        .padding(.vertical, 48)
                }
                .scrollIndicators(.hidden)
            } else {
                Text("图片无法读取")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.18), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭图片详情")
            .padding(.top, 18)
            .padding(.trailing, 18)
        }
    }
}

struct ConversationHistoryGroup: Identifiable {
    let date: Date
    let turnCount: Int

    var id: String {
        ChatDateFormatters.storage.string(from: date)
    }
}

struct HistorySidebar: View {
    let groups: [ConversationHistoryGroup]
    let selectedDateKey: String
    let onSelect: (ConversationHistoryGroup) -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("历史对话")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.black)

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x6B6B6B))
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭历史对话")
            }

            if groups.isEmpty {
                Text("暂无历史对话")
                    .font(.system(size: 14))
                    .foregroundStyle(Color(hex: 0x8A8A8A))
                    .padding(.top, 12)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(groups) { group in
                            Button {
                                onSelect(group)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(ChatDateFormatters.display.string(from: group.date))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.black)

                                        Text("\(group.turnCount) 轮对话")
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color(hex: 0x777777))
                                    }

                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(
                                    group.id == selectedDateKey ? Color(hex: 0xECECEC) : Color(hex: 0xF6F6F6),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }

            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 58)
        .padding(.bottom, 24)
        .frame(width: 292)
        .frame(maxHeight: .infinity)
        .background(.white)
        .ignoresSafeArea(edges: .vertical)
    }
}

enum SpeechInputState {
    case idle
    case recording
    case recognizing
}

struct InputBar: View {
    @Binding var text: String
    let attachments: [PendingChatAttachment]
    let placeholder: String
    let leadingAccessibilityLabel: String
    let trailingAccessibilityLabel: String
    let trailingTitle: String
    let isSending: Bool
    let speechState: SpeechInputState
    let speechStatusMessage: String
    let showInputHints: Bool
    @Binding var isExternalTextEditing: Bool
    let resetToken: Int
    let onSelectAttachmentSource: (ChatAttachmentSource) -> Void
    let onStartSpeech: (() -> Void)?
    let onStopSpeech: (() -> Void)?
    let onRemoveAttachment: (PendingChatAttachment.ID) -> Void
    let onSubmit: () -> Void
    @State private var isPressingSpeech = false
    @State private var isEditingText = false
    @State private var speechPressWorkItem: DispatchWorkItem?
    @State private var didTriggerSpeechStart = false
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !attachments.isEmpty {
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(attachments) { attachment in
                            PendingAttachmentPreview(
                                attachment: attachment,
                                onRemove: {
                                    onRemoveAttachment(attachment.id)
                                }
                            )
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .padding(.horizontal, 10)
            }

            if showInputHints, !speechStatusMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(speechStatusMessage)
                    .font(.system(size: 12))
                    .foregroundStyle(Color(hex: 0x777777))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .center)
            }

            if onStartSpeech != nil {
                speechInputRow
            } else {
                textInputRow
            }
        }
        .onChange(of: isTextFieldFocused) {
            if !isTextFieldFocused, onStartSpeech != nil {
                isEditingText = false
                isExternalTextEditing = false
            }
        }
        .onChange(of: isEditingText) {
            if onStartSpeech != nil {
                isExternalTextEditing = isEditingText
            }
        }
        .onChange(of: resetToken) {
            resetInputState()
        }
    }

    private var speechInputRow: some View {
        Group {
            if isEditingText {
                HStack(spacing: 13) {
                    uploadButton
                mixedTextInput
                }
                .inputCapsuleBackground(isActive: isSpeechActive)
            } else {
                ZStack {
                    HStack(spacing: 13) {
                        uploadButton
                        speechPressInput
                    }
                    .inputCapsuleBackground(isActive: isSpeechActive)

                    if isSpeechActive {
                        HStack(spacing: 10) {
                            VoiceRecognitionIndicator()

                            Text("识别中")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.horizontal, 18)
                        .allowsHitTesting(false)
                    }
                }
            }
        }
    }

    private var speechPressInput: some View {
        ZStack(alignment: .leading) {
            if !isSpeechActive {
                Text("试试按住说话")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x7A7A7A))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isPressingSpeech, !isSending, speechState == .idle else { return }
                    isPressingSpeech = true
                    didTriggerSpeechStart = false
                    scheduleSpeechStart()
                }
                .onEnded { _ in
                    let didStartSpeech = didTriggerSpeechStart || speechState == .recording
                    speechPressWorkItem?.cancel()
                    speechPressWorkItem = nil
                    isPressingSpeech = false
                    didTriggerSpeechStart = false

                    if didStartSpeech {
                        onStopSpeech?()
                    } else if speechState == .idle {
                        enterTextEditing()
                    }
                }
        )
        .opacity(isSending ? 0.55 : 1)
        .accessibilityLabel(isSpeechActive ? "正在识别" : "长按说话")
    }

    private var mixedTextInput: some View {
        HStack(spacing: 10) {
            TextField(placeholder, text: $text)
                .focused($isTextFieldFocused)
                .font(.system(size: 16))
                .foregroundStyle(Color(hex: 0x777777))
                .textInputAutocapitalization(.never)
                .submitLabel(.send)
                .onSubmit(onSubmit)

            Button(action: onSubmit) {
                if isSending {
                    ProgressView()
                        .frame(width: 42, height: 28)
                } else {
                    Text(trailingTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background(Color.black, in: Capsule())
                }
            }
            .buttonStyle(.plain)
            .disabled(isSending)
            .accessibilityLabel(trailingAccessibilityLabel)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 52)
    }

    private func scheduleSpeechStart() {
        speechPressWorkItem?.cancel()
        let workItem = DispatchWorkItem {
            guard isPressingSpeech, !isSending, speechState == .idle else { return }
            didTriggerSpeechStart = true
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            onStartSpeech?()
        }
        speechPressWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: workItem)
    }

    private func enterTextEditing() {
        isEditingText = true
        isExternalTextEditing = true
        DispatchQueue.main.async {
            isTextFieldFocused = true
        }
    }

    private func resetInputState() {
        speechPressWorkItem?.cancel()
        speechPressWorkItem = nil
        isPressingSpeech = false
        didTriggerSpeechStart = false
        isEditingText = false
        isExternalTextEditing = false
        isTextFieldFocused = false
    }

    private var textInputRow: some View {
        HStack(spacing: 13) {
            uploadButton

            TextField(placeholder, text: $text)
                .font(.system(size: 16))
                .foregroundStyle(Color(hex: 0x777777))
                .textInputAutocapitalization(.never)
                .submitLabel(.done)
                .onSubmit(onSubmit)

            Button(action: onSubmit) {
                if isSending {
                    ProgressView()
                        .frame(width: 42, height: 28)
                } else {
                    Text(trailingTitle)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background(Color.black, in: Capsule())
                }
            }
            .buttonStyle(.plain)
            .disabled(isSending)
            .accessibilityLabel(trailingAccessibilityLabel)
        }
        .inputCapsuleBackground(isActive: false)
    }

    private var uploadButton: some View {
        Menu {
            Button {
                onSelectAttachmentSource(.camera)
            } label: {
                Label("拍照", systemImage: "camera")
            }

            Button {
                onSelectAttachmentSource(.photoLibrary)
            } label: {
                Label("照片上传", systemImage: "photo")
            }

            Button {
                onSelectAttachmentSource(.file)
            } label: {
                Label("文件上传", systemImage: "doc")
            }
        } label: {
            uploadIcon
        }
        .buttonStyle(.plain)
        .disabled(isSending)
        .accessibilityLabel(leadingAccessibilityLabel)
    }

    private var uploadIcon: some View {
        Image(systemName: "plus")
            .font(.system(size: 16, weight: .medium))
            .foregroundStyle(Color(hex: 0x5B5B5B))
            .frame(width: 32, height: 52)
    }

    private var isSpeechActive: Bool {
        didTriggerSpeechStart || speechState == .recording || speechState == .recognizing
    }

    private var speechButtonBackground: Color {
        isSpeechActive ? Color.black : Color(hex: 0xF2F2F2)
    }
}

struct PendingAttachmentPreview: View {
    let attachment: PendingChatAttachment
    let onRemove: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            attachmentContent

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(Color.black.opacity(0.72), in: Circle())
            }
            .buttonStyle(.plain)
            .offset(x: 7, y: -7)
            .accessibilityLabel("移除附件")
        }
        .padding(.top, 7)
        .padding(.trailing, 7)
    }

    @ViewBuilder
    private var attachmentContent: some View {
        switch attachment.kind {
        case .image(let image):
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 74, height: 74)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .file:
            HStack(spacing: 8) {
                Image(systemName: "doc.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x5B5B5B))
                    .frame(width: 30, height: 30)
                    .background(Color(hex: 0xEFEFEF), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text(attachment.filename)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.black)
                        .lineLimit(1)

                    Text(attachment.mimeType)
                        .font(.system(size: 10))
                        .foregroundStyle(Color(hex: 0x777777))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 10)
            .frame(width: 176, height: 74, alignment: .leading)
            .background(Color(hex: 0xF6F6F6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

struct QuickCaptureInputBar: View {
    @Binding var text: String
    let placeholder: String
    let trailingTitle: String
    var axis: Axis = .horizontal
    var lineLimit: ClosedRange<Int> = 1...1
    @Binding var isEditing: Bool
    let onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            Image(systemName: "square.and.pencil")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color(hex: 0x5B5B5B))
                .frame(width: 28, height: 42)

            TextField(placeholder, text: $text, axis: axis)
                .focused($isFocused)
                .font(.system(size: 16))
                .foregroundStyle(Color(hex: 0x333333))
                .lineLimit(lineLimit)
                .textInputAutocapitalization(.never)
                .submitLabel(.done)
                .onSubmit(submit)
                .frame(minHeight: 42, alignment: .center)

            Button(action: submit) {
                Text(trailingTitle)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(Color.black, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(trimmedText.isEmpty)
            .opacity(trimmedText.isEmpty ? 0.45 : 1)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(Color(hex: 0xF2F2F2), in: RoundedRectangle(cornerRadius: 31, style: .continuous))
        .onTapGesture {
            isFocused = true
        }
        .onChange(of: isFocused) {
            isEditing = isFocused
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("取消") {
                    isFocused = false
                }

                Spacer()

                Button(trailingTitle) {
                    submit()
                }
                .disabled(trimmedText.isEmpty)
            }
        }
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func submit() {
        guard !trimmedText.isEmpty else { return }
        onSubmit()
        isFocused = false
    }
}

extension View {
    func inputCapsuleBackground(isActive: Bool) -> some View {
        padding(.horizontal, 18)
            .frame(height: 62)
            .background(
                isActive ? Color.black : Color(hex: 0xF2F2F2),
                in: RoundedRectangle(cornerRadius: 31, style: .continuous)
            )
    }
}

struct VoiceRecognitionIndicator: View {
    @State private var isAnimating = false

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<4, id: \.self) { index in
                Capsule()
                    .fill(.white)
                    .frame(width: 3, height: isAnimating ? CGFloat(9 + index * 3) : CGFloat(18 - index * 2))
                    .animation(
                        .easeInOut(duration: 0.42)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.08),
                        value: isAnimating
                    )
            }
        }
        .frame(width: 24, height: 22)
        .onAppear {
            isAnimating = true
        }
    }
}

struct CameraImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss

    let onImagePicked: (UIImage) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let parent: CameraImagePicker

        init(parent: CameraImagePicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImagePicked(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct TabItem: View {
    let tab: AppTab
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Image(tab.assetName)
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 25, height: 25)

                Text(tab.title)
                    .font(.system(size: 9))
            }
            .foregroundStyle(isSelected ? Color(hex: 0x404040) : Color(hex: 0xB0B0B0))
            .frame(width: 38)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
    }
}

enum AppTab: String, CaseIterable, Identifiable {
    case chat
    case todo
    case journal
    case stats

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chat: "对话"
        case .todo: "待办"
        case .journal: "日记"
        case .stats: "统计"
        }
    }

    var assetName: String {
        switch self {
        case .chat: "button-chat"
        case .todo: "todo"
        case .journal: "journal"
        case .stats: "data"
        }
    }
}
