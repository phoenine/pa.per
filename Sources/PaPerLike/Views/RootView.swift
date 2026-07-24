import SwiftUI

struct RootView: View {
    @ObservedObject var store: WallpaperStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Palette.panel.ignoresSafeArea()

            FeedView(store: store)
                .screenLayer(isActive: store.screen == .feed, reduceMotion: reduceMotion, offset: -10)

            LibraryView(store: store)
                .screenLayer(isActive: store.screen == .library, reduceMotion: reduceMotion, offset: 10)

            SettingsView(store: store)
                .screenLayer(isActive: store.screen == .settings, reduceMotion: reduceMotion, offset: 10)
        }
        .frame(width: AppMetrics.panelWidth, height: AppMetrics.panelHeight)
        .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.92), value: store.screen)
        .clipShape(RoundedRectangle(cornerRadius: AppMetrics.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppMetrics.cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
    }
}

private extension View {
    func screenLayer(isActive: Bool, reduceMotion: Bool, offset: CGFloat) -> some View {
        self
            .opacity(isActive ? 1 : 0)
            .scaleEffect(reduceMotion || isActive ? 1 : 0.985)
            .offset(x: reduceMotion || isActive ? 0 : offset)
            .allowsHitTesting(isActive)
            .accessibilityHidden(!isActive)
    }
}
