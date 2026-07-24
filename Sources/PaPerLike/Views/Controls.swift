import SwiftUI

struct IconOnlyButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 14, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.white.opacity(0.58))
                .frame(width: 25, height: 25)
        }
        .buttonStyle(IconOnlyButtonStyle())
    }
}

private struct IconOnlyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                Circle()
                    .fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0))
            }
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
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
            .background(Color.white.opacity(configuration.isPressed ? 0.26 : 0.18))
            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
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
                    .frame(width: 14, height: 14)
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
            VStack(spacing: 9) {
                HStack {
                    if let checked {
                        CheckRow(title: title, isOn: Binding(
                            get: { checked.wrappedValue },
                            set: { newValue in
                                checked.wrappedValue = newValue
                                withAnimation(.snappy(duration: 0.18)) {
                                    expanded = newValue
                                }
                            }
                        ))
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
                            .frame(width: 20, height: 18)
                    }
                    .buttonStyle(.plain)
                }
                if expanded {
                    content()
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        .onChange(of: checked?.wrappedValue) { newValue in
            guard let newValue else { return }
            withAnimation(.snappy(duration: 0.18)) {
                expanded = newValue
            }
        }
    }
}

struct SettingsCard<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            content()
        }
        .font(AppFont.lexend(14, weight: .semibold))
        .foregroundStyle(.white.opacity(0.9))
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
