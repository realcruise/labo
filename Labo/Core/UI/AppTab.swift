import SwiftUI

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
