import SwiftUI
import SwiftData

@main
struct LaboApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(for: [
            TodoItem.self,
            DiaryEntry.self,
            ChatConversation.self,
            ChatMessage.self,
            Attachment.self,
            ActivityEvent.self
        ])
    }
}
