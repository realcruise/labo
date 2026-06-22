import SwiftData
import SwiftUI

struct TodoRow: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var item: TodoItem
    let level: Int
    let onDelete: () -> Void
    let onEdit: (TodoItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                Button {
                    item.isCompleted.toggle()
                    item.updatedAt = Date()
                    try? modelContext.save()
                } label: {
                    ZStack {
                        Circle()
                            .stroke(item.isCompleted ? Color.black : Color(hex: 0x6C6F76), lineWidth: 1.4)
                            .background(
                                Circle()
                                    .fill(item.isCompleted ? Color.black : Color.clear)
                            )
                            .frame(width: level == 0 ? 27 : 23, height: level == 0 ? 27 : 23)

                        if item.isCompleted {
                            Image(systemName: "checkmark")
                                .font(.system(size: level == 0 ? 13 : 11, weight: .bold))
                                .foregroundStyle(.white)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.isCompleted ? "标记为未完成" : "标记为完成")

                Button {
                    onEdit(item)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(displayTitle)
                        .font(.system(size: level == 0 ? 16 : 15, weight: .regular))
                        .foregroundStyle(item.isCompleted ? Color(hex: 0x6F6F6F) : Color(hex: 0x151515))
                        .strikethrough(item.isCompleted, color: Color(hex: 0x6F6F6F))

                        if !todoMetadata.isEmpty {
                            HStack(spacing: 5) {
                                Image(systemName: metadataIconName)
                                    .font(.system(size: 12, weight: .regular))

                                Text(todoMetadata)
                                    .lineLimit(1)
                            }
                            .font(.system(size: 12, weight: .regular))
                            .foregroundStyle(Color(hex: 0x5F5F5F))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("编辑待办")

                Button {
                    cyclePriority()
                } label: {
                    Image(systemName: isImportant ? "star.fill" : "star")
                        .font(.system(size: level == 0 ? 25 : 21, weight: .regular))
                        .foregroundStyle(isImportant ? Color.black : Color(hex: 0x6C6F76))
                        .frame(width: 31, height: 31)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isImportant ? "取消重要" : "标记为重要")
            }
            .padding(.leading, CGFloat(level) * 34 + 18)
            .padding(.trailing, 17)
            .padding(.vertical, rowVerticalPadding)
            .frame(maxWidth: .infinity, minHeight: level == 0 ? 71 : 58, alignment: .center)

            if level == 0 {
                let children = item.children
                    .filter { $0.deletedAt == nil }
                    .sorted { $0.sortOrder < $1.sortOrder }

                if !children.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(children) { child in
                            TodoRow(item: child, level: 1, onDelete: {
                                TodoService.softDelete(child)
                                try? modelContext.save()
                            }, onEdit: onEdit)
                        }
                    }
                }
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: level == 0 ? 12 : 10, style: .continuous))
        .shadow(color: Color.black.opacity(level == 0 ? 0.08 : 0.04), radius: level == 0 ? 12 : 6, x: 0, y: level == 0 ? 6 : 3)
    }

    private func addChild() {
        guard level == 0 else { return }
        let nextSortOrder = (item.children.map(\.sortOrder).max() ?? 0) + 1
        let child = TodoItem(title: "", sortOrder: nextSortOrder, parent: item)
        item.children.append(child)
        item.updatedAt = Date()
        modelContext.insert(child)
        try? modelContext.save()
    }

    private func save() {
        item.updatedAt = Date()
        try? modelContext.save()
    }

    private func cyclePriority() {
        item.priority = isImportant ? "normal" : "high"
        item.updatedAt = Date()
        try? modelContext.save()
    }

    private var isImportant: Bool {
        item.isImportantPriority
    }

    private var displayTitle: String {
        let title = item.title.trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? "Todo" : title
    }

    private var metadataIconName: String {
        let dueText = item.dueText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return dueText.localizedCaseInsensitiveContains("tomorrow") || dueText.contains("明天") ? "bell" : "sun.max"
    }

    private var todoMetadata: String {
        let dueText = item.dueText?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let childSummary = childProgressSummary

        if !dueText.isEmpty {
            return ([dueText, childSummary])
                .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
                .joined(separator: " · ")
        }

        return ([item.note.trimmingCharacters(in: .whitespacesAndNewlines), childSummary])
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    private var childProgressSummary: String? {
        guard level == 0 else { return nil }
        let visibleChildren = item.children.filter { $0.deletedAt == nil && !$0.isPlaceholder }
        guard !visibleChildren.isEmpty else { return nil }
        let completed = visibleChildren.filter(\.isCompleted).count
        return "\(completed) of \(visibleChildren.count)"
    }

    private var rowVerticalPadding: CGFloat {
        todoMetadata.isEmpty ? 18 : 13
    }
}

