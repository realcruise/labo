import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers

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
