import SwiftData
import SwiftUI

enum DiaryEditorSheetMode: Identifiable, Equatable {
    case new
    case edit(String)

    var id: String {
        switch self {
        case .new:
            return "new"
        case .edit(let id):
            return "edit-\(id)"
        }
    }
}

struct DiaryFeatureView: View {
    @Environment(\.modelContext) private var modelContext
    let entries: [DiaryEntry]
    @State private var editorMode: DiaryEditorSheetMode?

    private var activeEntries: [DiaryEntry] {
        entries.filter { $0.deletedAt == nil }
    }

    var body: some View {
        DiaryListView(entries: activeEntries, onDelete: deleteEntry) { action in
            switch action {
            case .new:
                editorMode = .new
            case .open(let id):
                editorMode = .edit(id)
            }
        }
        .sheet(item: $editorMode) { mode in
            DiaryEditorView(entry: editorEntry(for: mode)) { action in
                switch action {
                case .cancel:
                    editorMode = nil
                case .save(let entry):
                    upsert(entry)
                    editorMode = nil
                }
            }
            .presentationDetents([.height(620)])
            .presentationDragIndicator(.visible)
        }
        .task {
            seedOrMigrateIfNeeded()
        }
    }

    private func editorEntry(for mode: DiaryEditorSheetMode) -> DiaryEntry? {
        switch mode {
        case .new:
            return nil
        case .edit(let id):
            return activeEntries.first { $0.id == id }
        }
    }

    private func upsert(_ entry: DiaryEntry) {
        if let existing = entries.first(where: { $0.id == entry.id }) {
            existing.title = entry.title
            existing.content = entry.content
            existing.images = entry.images
            existing.date = entry.date
            existing.updatedAt = entry.updatedAt
        } else {
            modelContext.insert(entry)
        }

        try? modelContext.save()
    }

    private func deleteEntry(_ entry: DiaryEntry) {
        entry.deletedAt = Date()
        entry.updatedAt = DiaryStore.nowString()
        try? modelContext.save()
    }

    private func seedOrMigrateIfNeeded() {
        guard entries.isEmpty else { return }

        if !DiaryStore.isLegacyMigrationComplete() {
            let legacyEntries = DiaryStore.loadLegacyEntries()
            if !legacyEntries.isEmpty {
                for entry in legacyEntries {
                    modelContext.insert(DiaryEntry(
                        id: entry.id,
                        title: entry.title,
                        content: entry.content,
                        images: entry.images,
                        date: entry.date,
                        createdAt: entry.createdAt,
                        updatedAt: entry.updatedAt
                    ))
                }
                DiaryStore.markLegacyMigrationComplete()
                try? modelContext.save()
                return
            }

            DiaryStore.markLegacyMigrationComplete()
        }

        for entry in DiaryStore.mockEntries() {
            modelContext.insert(entry)
        }
        try? modelContext.save()
    }
}
