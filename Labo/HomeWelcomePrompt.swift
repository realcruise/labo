import SwiftUI

struct HomeWelcomePrompt: View {
    let items: [DailyFocusItem]
    let isGeneratingDailyFocus: Bool
    let onSelectPrompt: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Hi，Cruise")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.black)
                .padding(.bottom, 12)

            Text("今天发生了什么")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(hex: 0x6B6B6B))
                .padding(.bottom, 30)

            recommendations
                .padding(.horizontal, -6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var recommendations: some View {
        VStack(alignment: .leading, spacing: 12) {
            if items.isEmpty {
                FlowLayout(horizontalSpacing: 13, verticalSpacing: 13) {
                    TipButton(title: isGeneratingDailyFocus ? "正在生成今日关注" : "今天的重点是什么") {
                        onSelectPrompt("今天的重点是什么")
                    }
                    TipButton(title: "明天下午提醒我整理销售数据") {
                        onSelectPrompt("明天下午提醒我整理销售数据")
                    }
                    TipButton(title: "总结一下这张图片") {
                        onSelectPrompt("总结一下这张图片")
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("今日关注")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color(hex: 0x6B6B6B))

                    ForEach(items) { item in
                        Button {
                            onSelectPrompt(item.title)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.title)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Color(hex: 0x2F2F2F))
                                    .fixedSize(horizontal: false, vertical: true)

                                if !item.reason.isEmpty {
                                    Text(item.reason)
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color(hex: 0x777777))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Color(hex: 0xF5F5F5), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }
}
