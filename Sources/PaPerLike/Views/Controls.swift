import SwiftUI

struct IconOnlyButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.white.opacity(0.66))
                .frame(width: 26, height: 26)
        }
        .buttonStyle(IconOnlyButtonStyle())
    }
}

private struct IconOnlyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color.white.opacity(configuration.isPressed ? 0.16 : 0.08))
                    .overlay {
                        Circle()
                            .strokeBorder(Color.white.opacity(configuration.isPressed ? 0.2 : 0.1), lineWidth: 1)
                    }
            }
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.snappy(duration: 0.14), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppFont.lexend(12, weight: .bold))
            .foregroundStyle(.white.opacity(0.86))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Color.white.opacity(configuration.isPressed ? 0.22 : 0.16))
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

struct CheckRow: View {
    let title: String
    @Binding var isOn: Bool

    var body: some View {
        Button {
            isOn.toggle()
        } label: {
            HStack(spacing: 9) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(isOn ? Palette.blue : Color.white.opacity(0.16))
                    .frame(width: 15, height: 15)
                    .overlay {
                        if isOn {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(.white)
                        }
                    }
                Text(title)
                    .font(AppFont.lexend(13, weight: .bold))
                    .foregroundStyle(Palette.text)
                Spacer()
            }
        }
        .buttonStyle(.plain)
    }
}

struct ChevronRow<Content: View>: View {
    let title: String
    let checked: Binding<Bool>?
    @Binding var expanded: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        SettingsCard {
            VStack(spacing: 10) {
                HStack {
                    if let checked {
                        CheckRow(title: title, isOn: checked)
                    } else {
                        Text(title)
                            .font(AppFont.lexend(13, weight: .bold))
                            .foregroundStyle(Palette.text)
                        Spacer()
                    }
                    Button {
                        withAnimation(.snappy(duration: 0.18)) {
                            expanded.toggle()
                        }
                    } label: {
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.42))
                            .frame(width: 22, height: 18)
                    }
                    .buttonStyle(.plain)
                }
                if expanded {
                    content()
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
    }
}

struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .font(AppFont.lexend(14, weight: .semibold))
        .foregroundStyle(.white.opacity(0.9))
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(red: 0.18, green: 0.2, blue: 0.27))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
}
