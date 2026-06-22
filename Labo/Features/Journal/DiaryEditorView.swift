import SwiftData
import SwiftUI
import PhotosUI

enum DiaryEditorAction {
    case cancel
    case save(DiaryEntry)
}

struct DiaryEditorView: View {
    let entry: DiaryEntry?
    let onAction: (DiaryEditorAction) -> Void

    @State private var title: String
    @State private var content: String
    @State private var images: [String]
    @State private var date: Date
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showEmptyAlert = false
    @FocusState private var focusedField: DiaryEditorField?

    private let maxContentCount = 2000

    private enum DiaryEditorField {
        case title
        case content
    }

    init(entry: DiaryEntry?, onAction: @escaping (DiaryEditorAction) -> Void) {
        self.entry = entry
        self.onAction = onAction
        _title = State(initialValue: entry?.title ?? "")
        _content = State(initialValue: entry?.content ?? "")
        _images = State(initialValue: entry?.images ?? [])
        _date = State(initialValue: entry.map { DiaryStore.date(from: $0.date) } ?? Date())
    }

    var body: some View {
        VStack(spacing: 0) {
            editorHeader

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    DiaryImagePicker(images: $images, selectedItems: $selectedPhotoItems)

                    VStack(alignment: .leading, spacing: 12) {
                        TextField("给今天起个标题", text: $title)
                            .focused($focusedField, equals: .title)
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color(hex: 0x6F6F6F))
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .content
                            }

                        ZStack(alignment: .topLeading) {
                            TextEditor(text: limitedContentBinding)
                                .focused($focusedField, equals: .content)
                                .font(.system(size: 15, weight: .semibold))
                                .lineSpacing(5)
                                .foregroundStyle(Color(hex: 0x777777))
                                .frame(minHeight: 138)
                                .padding(.horizontal, -4)
                                .scrollContentBackground(.hidden)

                            if content.isEmpty {
                                Text("今天发生了什么")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Color(hex: 0xB0B0B0))
                                    .padding(.top, 8)
                                    .allowsHitTesting(false)
                            }
                        }

                        Text("\(content.count)/\(maxContentCount)")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Color(hex: 0xB0B0B0))
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    .padding(18)
                    .background(Color(hex: 0xF5F5F5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

                    HStack(spacing: 8) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 14, weight: .semibold))

                        Text("本地记录")
                            .font(.system(size: 14, weight: .semibold))

                        Spacer()

                        DatePicker("", selection: $date, displayedComponents: .date)
                            .labelsHidden()
                            .datePickerStyle(.compact)
                            .tint(.black)
                            .environment(\.locale, Locale(identifier: "zh_CN"))
                    }
                    .foregroundStyle(Color(hex: 0x9A9A9A))
                    .padding(.horizontal, 18)
                    .frame(height: 50)
                    .background(Color(hex: 0xF5F5F5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)

            Spacer(minLength: 0)

            HStack(spacing: 12) {
                Button("取消") {
                    onAction(.cancel)
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color(hex: 0x333333))
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color(hex: 0xD9D9D9), lineWidth: 1)
                }
                .buttonStyle(.plain)

                Button("保存", action: save)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(.black, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .buttonStyle(.plain)
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity)
        .background(Color(hex: 0xFAFAFA))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                focusedField = entry == nil ? .content : nil
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("收起") {
                    focusedField = nil
                }

                Spacer()

                Button("保存", action: save)
            }
        }
        .alert("内容为空", isPresented: $showEmptyAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("请至少填写标题、正文或添加一张图片。")
        }
    }

    private var editorHeader: some View {
        HStack {
            Button {
                onAction(.cancel)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 42, height: 42)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("取消")

            Spacer()

            VStack(spacing: 2) {
                Text(entry == nil ? "新增日记" : "编辑日记")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x222222))

                Text(DiaryDateFormatters.editorDate.string(from: date))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Color(hex: 0x8A8A8A))
            }

            Spacer()

            Button("保存", action: save)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.black)
                .frame(width: 42, height: 42)
            .buttonStyle(.plain)
            .accessibilityLabel("保存")
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 8)
        .background(Color(hex: 0xFAFAFA))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color(hex: 0xEEEEEE))
                .frame(height: 0.5)
        }
    }

    private var limitedContentBinding: Binding<String> {
        Binding(
            get: { content },
            set: { content = String($0.prefix(maxContentCount)) }
        )
    }

    private func save() {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty || !trimmedContent.isEmpty || !images.isEmpty else {
            showEmptyAlert = true
            return
        }

        let now = DiaryStore.nowString()
        let finalTitle: String
        if trimmedTitle.isEmpty {
            finalTitle = String(trimmedContent.prefix(12))
        } else {
            finalTitle = trimmedTitle
        }

        let updatedEntry = DiaryEntry(
            id: entry?.id ?? UUID().uuidString,
            title: finalTitle.isEmpty ? "无标题日记" : finalTitle,
            content: trimmedContent,
            images: images,
            date: DiaryStore.dateString(from: date),
            createdAt: entry?.createdAt ?? now,
            updatedAt: now
        )

        let removedImages = Set(entry?.images ?? []).subtracting(images)
        DiaryStore.deleteImages(Array(removedImages))
        onAction(.save(updatedEntry))
    }
}
