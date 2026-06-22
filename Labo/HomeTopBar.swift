import SwiftUI

struct HomeTopBar: View {
    let onOpenHistory: () -> Void

    var body: some View {
        HStack {
            Button(action: onOpenHistory) {
                SettingsGlyph()
                    .frame(width: 18, height: 9)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("菜单")

            Spacer()

            Image("LaboLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 86, height: 36)
                .accessibilityLabel("Labo")

            Spacer()

            NavigationLink {
                SettingsOverviewView()
            } label: {
                Image("Avatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 25, height: 25)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("设置")
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Color.white.ignoresSafeArea(edges: .top))
        .zIndex(1)
    }
}
