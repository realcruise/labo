import Foundation
import SwiftData

enum TodoService {
    @discardableResult
    static func create(
        from todo: AITodoPayload,
        sourceMessage: String,
        todos: [TodoItem],
        modelContext: ModelContext
    ) -> Bool {
        let title = todo.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return false }

        let note = todo.description?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let dueDate = emptyAsNil(todo.dueDate)
        let dueTime = emptyAsNil(todo.dueTime)
        let priority = emptyAsNil(todo.priority) ?? "normal"
        let now = Date()
        let dueText = [dueDate, dueTime].compactMap { $0 }.joined(separator: " ")
        let activeRootTodos = todos.filter { $0.parent == nil && $0.deletedAt == nil }
        let nextSortOrder = (todos.map(\.sortOrder).max() ?? 0) + 1

        if activeRootTodos.count == 1,
           let placeholder = activeRootTodos.first,
           placeholder.isPlaceholder {
            placeholder.title = title
            placeholder.note = note
            placeholder.dueText = dueText.isEmpty ? nil : dueText
            placeholder.priority = priority
            placeholder.isCompleted = false
            placeholder.updatedAt = now
            return true
        }

        modelContext.insert(TodoItem(
            title: title,
            note: note,
            dueText: dueText.isEmpty ? nil : dueText,
            priority: priority,
            sortOrder: nextSortOrder,
            createdAt: now,
            updatedAt: now
        ))
        return true
    }

    static func softDelete(_ item: TodoItem) {
        item.deletedAt = Date()
        item.updatedAt = Date()
    }

    private static func emptyAsNil(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }
}

extension TodoItem {
    var isPlaceholder: Bool {
        deletedAt == nil
            && title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && children.filter { $0.deletedAt == nil }.isEmpty
    }
}
