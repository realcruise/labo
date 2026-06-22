import SwiftData
import SwiftUI

struct TodoInboxView: View {
    @Environment(\.modelContext) private var modelContext
    let todos: [TodoItem]
    @Binding var query: String
    @State private var quickRange: TodoQuickRange = .today
    @State private var editorMode: TodoEditorMode?

    private var rootTodos: [TodoItem] {
        todos
            .filter { $0.parent == nil && $0.deletedAt == nil }
            .sorted { $0.sortOrder > $1.sortOrder }
    }

    private var visibleTodos: [TodoItem] {
        rootTodos.filter {
            !$0.isPlaceholder
                && $0.matches(quickRange)
                && (query.isEmpty || $0.matches(query))
        }
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            VStack(alignment: .leading, spacing: 18) {
                TodoRangeHeader(range: $quickRange)
                    .padding(.horizontal, 24)
                    .padding(.top, 22)

                todoList
            }

            Button {
                editorMode = .new
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(.black, in: Circle())
                    .shadow(color: .black.opacity(0.14), radius: 10, x: 0, y: 6)
            }
            .buttonStyle(.plain)
            .padding(.trailing, 24)
            .padding(.bottom, 22)
            .accessibilityLabel("新增待办")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.white)
        .onAppear(perform: ensureEmptyTodo)
        .onChange(of: todos.count) {
            ensureEmptyTodo()
        }
        .sheet(item: $editorMode) { mode in
            TodoEditorView(draft: draft(for: mode)) { action in
                handleEditorAction(action, mode: mode)
            }
            .presentationDetents([.height(540)])
            .presentationDragIndicator(.visible)
        }
    }

    private var todoList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 11) {
                ForEach(visibleTodos) { todo in
                    TodoRow(item: todo, level: 0) {
                        remove(todo)
                    } onEdit: { item in
                        editorMode = .edit(item.id)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 84)
        }
        .scrollIndicators(.hidden)
    }

    private func remove(_ item: TodoItem) {
        TodoService.softDelete(item)
        try? modelContext.save()
    }

    private func ensureEmptyTodo() {
        guard rootTodos.isEmpty else { return }
        modelContext.insert(TodoItem(title: ""))
        try? modelContext.save()
    }

    private func draft(for mode: TodoEditorMode) -> TodoDraft {
        switch mode {
        case .new:
            return TodoDraft()
        case .edit(let id):
            guard let item = todos.first(where: { $0.id == id }) else {
                return TodoDraft()
            }
            return TodoDraft(item: item)
        }
    }

    private func handleEditorAction(_ action: TodoEditorAction, mode: TodoEditorMode) {
        switch action {
        case .cancel:
            editorMode = nil
        case .save(let draft):
            save(draft, mode: mode)
            editorMode = nil
        }
    }

    private func save(_ draft: TodoDraft, mode: TodoEditorMode) {
        let title = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let dueText = draft.dueText.trimmingCharacters(in: .whitespacesAndNewlines)
        let priority = draft.isImportant ? "high" : "normal"
        guard !title.isEmpty || !note.isEmpty || !dueText.isEmpty else { return }

        let now = Date()
        switch mode {
        case .new:
            if let placeholder = rootTodos.first(where: { $0.isPlaceholder }) {
                placeholder.title = title.isEmpty ? "Todo" : title
                placeholder.note = note
                placeholder.dueText = dueText.isEmpty ? nil : dueText
                placeholder.priority = priority
                placeholder.isCompleted = draft.isCompleted
                placeholder.updatedAt = now
            } else {
                let nextSortOrder = (todos.map(\.sortOrder).max() ?? 0) + 1
                modelContext.insert(TodoItem(
                    title: title.isEmpty ? "Todo" : title,
                    note: note,
                    dueText: dueText.isEmpty ? nil : dueText,
                    priority: priority,
                    isCompleted: draft.isCompleted,
                    sortOrder: nextSortOrder,
                    createdAt: now,
                    updatedAt: now
                ))
            }
        case .edit(let id):
            guard let item = todos.first(where: { $0.id == id }) else { return }
            item.title = title.isEmpty ? "Todo" : title
            item.note = note
            item.dueText = dueText.isEmpty ? nil : dueText
            item.priority = priority
            item.isCompleted = draft.isCompleted
            item.updatedAt = now
        }

        try? modelContext.save()
    }
}
