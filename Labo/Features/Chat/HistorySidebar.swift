import SwiftUI

struct ConversationHistoryGroup: Identifiable {
    let date: Date
    let turnCount: Int

    var id: String {
        ChatDateFormatters.storage.string(from: date)
    }
}

struct HistorySidebar: View {
    let groups: [ConversationHistoryGroup]
    let selectedDateKey: String
    let onSelect: (ConversationHistoryGroup) -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("历史对话")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.black)

                Spacer()

                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x6B6B6B))
                        .frame(width: 30, height: 30)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("关闭历史对话")
            }

            if groups.isEmpty {
                Text("暂无历史对话")
                    .font(.system(size: 14))
                    .foregroundStyle(Color(hex: 0x8A8A8A))
                    .padding(.top, 12)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(groups) { group in
                            Button {
                                onSelect(group)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(ChatDateFormatters.display.string(from: group.date))
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(.black)

                                        Text("\(group.turnCount) 轮对话")
                                            .font(.system(size: 12))
                                            .foregroundStyle(Color(hex: 0x777777))
                                    }

                                    Spacer()
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(
                                    group.id == selectedDateKey ? Color(hex: 0xECECEC) : Color(hex: 0xF6F6F6),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }

            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 58)
        .padding(.bottom, 24)
        .frame(width: 292)
        .frame(maxHeight: .infinity)
        .background(.white)
        .ignoresSafeArea(edges: .vertical)
    }
}
