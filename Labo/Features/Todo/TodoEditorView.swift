import SwiftUI

enum TodoEditorMode: Identifiable {
    case new
    case edit(String)

    var id: String {
        switch self {
        case .new:
            "new"
        case .edit(let id):
            "edit-\(id)"
        }
    }
}

enum TodoEditorAction {
    case cancel
    case save(TodoDraft)
}

struct TodoDraft {
    var title = ""
    var note = ""
    var dueText = ""
    var isImportant = false
    var isCompleted = false

    init() {}

    init(title: String, note: String, dueText: String, isImportant: Bool, isCompleted: Bool) {
        self.title = title
        self.note = note
        self.dueText = dueText
        self.isImportant = isImportant
        self.isCompleted = isCompleted
    }

    init(item: TodoItem) {
        title = item.title
        note = item.note
        dueText = item.dueText ?? ""
        isImportant = item.isImportantPriority
        isCompleted = item.isCompleted
    }
}

struct TodoEditorView: View {
    let draft: TodoDraft
    let onAction: (TodoEditorAction) -> Void

    @State private var title: String
    @State private var note: String
    @State private var dueText: String
    @State private var isImportant: Bool
    @State private var isCompleted: Bool
    @State private var showEmptyAlert = false
    @FocusState private var focusedField: TodoEditorField?

    private enum TodoEditorField {
        case title
        case note
        case dueText
    }

    init(draft: TodoDraft, onAction: @escaping (TodoEditorAction) -> Void) {
        self.draft = draft
        self.onAction = onAction
        _title = State(initialValue: draft.title)
        _note = State(initialValue: draft.note)
        _dueText = State(initialValue: draft.dueText)
        _isImportant = State(initialValue: draft.isImportant)
        _isCompleted = State(initialValue: draft.isCompleted)
    }

    var body: some View {
        VStack(spacing: 0) {
            editorHeader

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    TodoFormField(label: "待办内容", required: true) {
                        TextField("请输入待办内容", text: $title, axis: .vertical)
                            .focused($focusedField, equals: .title)
                            .font(.system(size: 15))
                            .foregroundStyle(Color(hex: 0x222222))
                            .lineLimit(1...3)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .note
                            }
                    }

                    TodoFormField(label: "说明", required: false) {
                        TextField("补充说明", text: $note, axis: .vertical)
                            .focused($focusedField, equals: .note)
                            .font(.system(size: 15))
                            .foregroundStyle(Color(hex: 0x222222))
                            .lineLimit(1...4)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .dueText
                            }
                    }

                    TodoFormField(label: "时间", required: false) {
                        TextField("今日、明天、本周五", text: $dueText)
                            .focused($focusedField, equals: .dueText)
                            .font(.system(size: 15))
                            .foregroundStyle(Color(hex: 0x222222))
                            .submitLabel(.done)
                            .onSubmit(save)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("状态")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x444444))

                        HStack(spacing: 10) {
                            TogglePill(title: "重要", systemImage: "star.fill", isOn: $isImportant)
                            TogglePill(title: "完成", systemImage: "checkmark", isOn: $isCompleted)
                            Spacer(minLength: 0)
                        }
                    }
                }
                .padding(16)
                .background(.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(hex: 0xE6E6E6), lineWidth: 1)
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)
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
                focusedField = .title
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("取消") {
                    focusedField = nil
                }

                Spacer()

                Button("保存", action: save)
            }
        }
        .alert("内容为空", isPresented: $showEmptyAlert) {
            Button("知道了", role: .cancel) {}
        } message: {
            Text("请至少填写待办内容、说明或时间。")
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

            Text(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "新增待办" : "编辑待办")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color(hex: 0x222222))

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

    private func save() {
        let nextDraft = TodoDraft(
            title: title,
            note: note,
            dueText: dueText,
            isImportant: isImportant,
            isCompleted: isCompleted
        )
        guard !nextDraft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !nextDraft.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !nextDraft.dueText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            showEmptyAlert = true
            return
        }

        onAction(.save(nextDraft))
    }
}
