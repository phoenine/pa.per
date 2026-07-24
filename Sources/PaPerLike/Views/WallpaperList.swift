import SwiftUI

struct WallpaperList: View {
    let wallpapers: [Wallpaper]
    @ObservedObject var store: WallpaperStore
    @State private var hoveredWallpaperID: Wallpaper.ID?

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 0) {
                ForEach(wallpapers) { wallpaper in
                    WallpaperTile(
                        wallpaper: wallpaper,
                        isHovered: hoveredWallpaperID == wallpaper.id,
                        setAllDesktops: { store.setDesktopImage(wallpaper, allDesktops: true) },
                        setCurrentDesktop: { store.setDesktopImage(wallpaper, allDesktops: false) }
                    )
                    .id(wallpaper.id)
                    .contentShape(Rectangle())
                    .onHover { hovering in
                        hoveredWallpaperID = hovering ? wallpaper.id : nil
                    }
                    .onAppear {
                        store.loadMoreDiscoverWallpapersIfNeeded(current: wallpaper)
                    }
                }
            }
            .frame(width: AppMetrics.panelWidth)
        }
        .scrollIndicators(.hidden)
        .frame(width: AppMetrics.panelWidth + AppMetrics.hiddenScrollerWidth, alignment: .leading)
        .frame(width: AppMetrics.panelWidth, alignment: .leading)
        .clipped()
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
