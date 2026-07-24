import SwiftUI

struct WallpaperList: View {
    let wallpapers: [Wallpaper]
    @ObservedObject var store: WallpaperStore
    var showsDiscoverRefresh = false
    @State private var hoveredWallpaperID: Wallpaper.ID?
    private var topAnchorID: String {
        "wallpaper-list-top-\(store.selectedSection.id)"
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    Color.clear
                        .frame(height: 0)
                        .id(topAnchorID)

                    ForEach(wallpapers) { wallpaper in
                        WallpaperTile(
                            wallpaper: wallpaper,
                            isHovered: hoveredWallpaperID == wallpaper.id,
                            strings: store.strings,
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
            .onChange(of: store.selectedSection) { _ in
                proxy.scrollTo(topAnchorID, anchor: .top)
            }
            .overlay(alignment: .bottomLeading) {
                if showsDiscoverRefresh {
                    RefreshButton(isLoading: store.isLoading(store.selectedSection)) {
                        withAnimation(.snappy(duration: 0.28)) {
                            proxy.scrollTo(topAnchorID, anchor: .top)
                        }
                        store.refreshSelectedSectionWallpapers()
                    }
                    .help(store.strings.refreshCurrent)
                    .padding(.leading, 10)
                    .padding(.bottom, 10)
                }
            }
        }
    }
}
