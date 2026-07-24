import SwiftUI

struct WallpaperList: View {
    let wallpapers: [Wallpaper]
    @ObservedObject var store: WallpaperStore

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: 0) {
                ForEach(wallpapers) { wallpaper in
                    WallpaperTile(
                        wallpaper: wallpaper,
                        setAllDesktops: { store.setDesktopImage(wallpaper, allDesktops: true) },
                        setCurrentDesktop: { store.setDesktopImage(wallpaper, allDesktops: false) }
                    )
                    .onAppear {
                        store.loadMoreDiscoverWallpapersIfNeeded(current: wallpaper)
                    }
                }
            }
            .frame(width: AppMetrics.panelWidth)
        }
        .scrollIndicators(.hidden)
        .frame(width: AppMetrics.panelWidth)
        .overlay(alignment: .bottom) {
            if !store.statusText.isEmpty {
                Text(store.statusText)
                    .font(AppFont.lexend(11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.black.opacity(0.72))
                    .clipShape(Capsule())
                    .padding(.bottom, 10)
            }
        }
    }
}
