import SwiftUI
import UIKit

struct SettingsGlyph: View {
    var body: some View {
        Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: 0, y: 1))
            path.addLine(to: CGPoint(x: size.width, y: 1))
            path.move(to: CGPoint(x: 0, y: size.height - 1))
            path.addLine(to: CGPoint(x: size.width * 0.56, y: size.height - 1))
            context.stroke(path, with: .color(.black), lineWidth: 2)
        }
    }
}

func settingsNavigationRow<Destination: View>(
    title: String,
    subtitle: String,
    systemImage: String,
    tint: Color,
    @ViewBuilder destination: () -> Destination
) -> some View {
    NavigationLink {
        destination()
    } label: {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(tint)
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 2)
    }
}

func validationStatusRow(iconName: String, color: Color, message: String) -> some View {
    HStack(alignment: .top, spacing: 10) {
        Image(systemName: iconName)
            .foregroundStyle(color)
            .frame(width: 20)

        Text(message)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
    .padding(.vertical, 2)
}

func settingsTextField(
    _ title: String,
    text: Binding<String>,
    placeholder: String = "",
    keyboardType: UIKeyboardType = .default
) -> some View {
    HStack(spacing: 16) {
        Text(title)
            .foregroundStyle(.primary)

        TextField(placeholder, text: text)
            .keyboardType(keyboardType)
            .multilineTextAlignment(.trailing)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
    }
}

func settingsSecureField(
    _ title: String,
    text: Binding<String>,
    placeholder: String = ""
) -> some View {
    HStack(spacing: 16) {
        Text(title)
            .foregroundStyle(.primary)

        SecureField(placeholder, text: text)
            .multilineTextAlignment(.trailing)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
    }
}
