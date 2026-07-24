import SwiftUI

struct RootView: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        ZStack {
            Palette.panel.ignoresSafeArea()

            switch store.screen {
            case .feed:
                FeedView(store: store)
            case .library:
                LibraryView(store: store)
            case .settings:
                SettingsView(store: store)
            }
        }
        .frame(width: AppMetrics.panelWidth, height: AppMetrics.panelHeight)
        .clipShape(RoundedRectangle(cornerRadius: AppMetrics.cornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppMetrics.cornerRadius, style: .continuous)
                .stroke(Color.white.opacity(0.18), lineWidth: 1)
        )
    }
}
