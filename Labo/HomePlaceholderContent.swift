import SwiftUI

struct HomePlaceholderContent: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.black)

            Text(subtitle)
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(hex: 0x6B6B6B))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 34)
    }
}
