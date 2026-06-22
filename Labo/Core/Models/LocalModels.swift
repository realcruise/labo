import Foundation
import SwiftData

@Model
final class TodoItem {
    @Attribute(.unique) var id: String
    var title: String
    var note: String
    var dueText: String?
    var priority: String?
    var isCompleted: Bool
    var sortOrder: Int
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
    var parent: TodoItem?
    @Relationship(deleteRule: .cascade) var children: [TodoItem]

    init(
        id: String = UUID().uuidString,
        title: String,
        note: String = "",
        dueText: String? = nil,
        priority: String? = nil,
        isCompleted: Bool = false,
        sortOrder: Int = 0,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        deletedAt: Date? = nil,
        parent: TodoItem? = nil,
        children: [TodoItem] = []
    ) {
        self.id = id
        self.title = title
        self.note = note
        self.dueText = dueText
        self.priority = priority
        self.isCompleted = isCompleted
        self.sortOrder = sortOrder
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.parent = parent
        self.children = children
    }
}

@Model
final class DiaryEntry {
    @Attribute(.unique) var id: String
    var title: String
    var content: String
    var images: [String]
    var date: String
    var createdAt: String
    var updatedAt: String
    var deletedAt: Date?

    init(
        id: String = UUID().uuidString,
        title: String,
        content: String,
        images: [String] = [],
        date: String,
        createdAt: String,
        updatedAt: String,
        deletedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.images = images
        self.date = date
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

@Model
final class ChatConversation {
    @Attribute(.unique) var id: String
    var title: String
    var createdAt: Date
    var updatedAt: Date
    var lastMessageAt: Date?
    var archivedAt: Date?

    init(
        id: String = UUID().uuidString,
        title: String = "新对话",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        lastMessageAt: Date? = nil,
        archivedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.lastMessageAt = lastMessageAt
        self.archivedAt = archivedAt
    }
}

@Model
final class ChatMessage {
    @Attribute(.unique) var id: String
    var conversationId: String
    var role: String
    var content: String
    var status: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        conversationId: String,
        role: String,
        content: String,
        status: String = "sent",
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.conversationId = conversationId
        self.role = role
        self.content = content
        self.status = status
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@Model
final class Attachment {
    @Attribute(.unique) var id: String
    var ownerType: String
    var ownerId: String
    var localPath: String
    var mimeType: String
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        ownerType: String,
        ownerId: String,
        localPath: String,
        mimeType: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.ownerType = ownerType
        self.ownerId = ownerId
        self.localPath = localPath
        self.mimeType = mimeType
        self.createdAt = createdAt
    }
}

@Model
final class ActivityEvent {
    @Attribute(.unique) var id: String
    var type: String
    var entityType: String
    var entityId: String
    var occurredAt: Date
    var metadataJSON: String

    init(
        id: String = UUID().uuidString,
        type: String,
        entityType: String,
        entityId: String,
        occurredAt: Date = Date(),
        metadataJSON: String = "{}"
    ) {
        self.id = id
        self.type = type
        self.entityType = entityType
        self.entityId = entityId
        self.occurredAt = occurredAt
        self.metadataJSON = metadataJSON
    }
}
