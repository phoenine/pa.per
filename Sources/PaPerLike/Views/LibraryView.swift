import SwiftUI

struct LibraryView: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        VStack(spacing: 0) {
            Header(store: store, title: store.strings.myWallpapers, showsBack: true, trailingSystemImage: "folder") {
                store.importLocalWallpapers()
            }

            WallpaperList(wallpapers: store.libraryWallpapers, store: store)
        }
    }
}
