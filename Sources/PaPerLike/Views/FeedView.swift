import SwiftUI

struct FeedView: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        VStack(spacing: 0) {
            FeedHeader(store: store)
            SectionTabs(selection: $store.selectedSection)
            WallpaperList(wallpapers: store.visibleWallpapers, store: store)
        }
    }
}

struct FeedHeader: View {
    @ObservedObject var store: WallpaperStore

    var body: some View {
        HStack(spacing: 14) {
            Text("pap.er")
                .font(AppFont.lexend(34, weight: .black))
                .foregroundStyle(Color.black.opacity(0.62))

            Spacer()

            IconOnlyButton(systemName: "circle.grid.3x3.fill") {
                store.screen = .library
            }
            .help("我的壁纸")

            IconOnlyButton(systemName: "gearshape") {
                store.screen = .settings
            }
            .help("设置")
        }
        .padding(.horizontal, 20)
        .padding(.top, 14)
        .padding(.bottom, 10)
    }
}

struct SectionTabs: View {
    @Binding var selection: AppSection

    var body: some View {
        HStack {
            ForEach(AppSection.allCases) { section in
                Button {
                    selection = section
                } label: {
                    VStack(spacing: 5) {
                        Text(section.rawValue)
                            .font(AppFont.lexend(13, weight: .bold))
                            .foregroundStyle(selection == section ? Color.white.opacity(0.9) : Palette.muted)
                        Rectangle()
                            .fill(selection == section ? Color.white.opacity(0.9) : Color.clear)
                            .frame(width: 22, height: 2)
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 44)
        .padding(.bottom, 8)
    }
}
