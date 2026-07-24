import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class WallpaperStore: ObservableObject {
    @Published var selectedSection: AppSection = .discover
    @Published var screen: Screen = .feed
    @Published var wallpapers: [Wallpaper] = StaticSampleProvider.feedSamples
    @Published var localWallpapers: [Wallpaper] = []
    @Published var hideLiuHaiScreen = true
    @Published var builtInScreenOnly = true
    @Published var randomWallpaper = false
    @Published var syncAllDesktops = true
    @Published var showMenuIcon = false
    @Published var launchAtLogin = false
    @Published var language = "简体中文"
    @Published var storageFolder = WallpaperStore.defaultStorageFolder
    @Published var statusText = ""
    @Published var isDiscoverLoading = false

    private let wallpaperService: WallpaperService
    private let desktopManager: DesktopWallpaperManager
    private let discoverPageSize = 10
    private var discoverNextCursor: String?
    private var discoverHasMore = true

    enum Screen {
        case feed
        case library
        case settings
    }

    init(
        wallpaperService: WallpaperService = WallpaperService(),
        desktopManager: DesktopWallpaperManager = DesktopWallpaperManager()
    ) {
        self.wallpaperService = wallpaperService
        self.desktopManager = desktopManager
        Task {
            await reloadDiscoverWallpapers()
        }
    }

    static var defaultStorageFolder: URL {
        FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first!
            .appendingPathComponent("pa.per", isDirectory: true)
    }

    var visibleWallpapers: [Wallpaper] {
        wallpapers.filter { $0.section == selectedSection }
    }

    var libraryWallpapers: [Wallpaper] {
        localWallpapers + StaticSampleProvider.librarySamples
    }

    func chooseStorageFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = storageFolder
        if panel.runModal() == .OK, let url = panel.url {
            storageFolder = url
            statusText = "壁纸库存储位置已更新"
        }
    }

    func importLocalWallpapers() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = [.image]
        if panel.runModal() == .OK {
            let imported = panel.urls.map(Wallpaper.local(url:))
            localWallpapers.append(contentsOf: imported)
            screen = .library
            statusText = "已导入 \(imported.count) 张本地壁纸"
        }
    }

    func setDesktopImage(_ wallpaper: Wallpaper, allDesktops: Bool? = nil) {
        Task {
            do {
                let fileURL = try await ImageCache(storageFolder: storageFolder).materialize(wallpaper)
                await wallpaperService.trackDownload(for: wallpaper)
                let shouldSyncAll = allDesktops ?? syncAllDesktops
                try desktopManager.setDesktopImage(fileURL, syncAllDesktops: shouldSyncAll)
                statusText = shouldSyncAll ? "已设置为桌面" : "已设置当前桌面"
            } catch {
                statusText = "设置失败：\(error.localizedDescription)"
            }
        }
    }

    func refreshDiscoverWallpapers() {
        Task {
            await reloadDiscoverWallpapers()
        }
    }

    func loadMoreDiscoverWallpapersIfNeeded(current wallpaper: Wallpaper) {
        guard selectedSection == .discover,
              wallpaperService.provider.source == .unsplash,
              discoverHasMore,
              !isDiscoverLoading else {
            return
        }

        let discoverWallpapers = wallpapers.filter { $0.section == .discover }
        guard let index = discoverWallpapers.firstIndex(where: { $0.id == wallpaper.id }),
              index >= 7 else {
            return
        }

        Task {
            await loadNextDiscoverPage()
        }
    }

    private func reloadDiscoverWallpapers() async {
        guard wallpaperService.provider.source == .unsplash else { return }
        guard !isDiscoverLoading else { return }

        do {
            isDiscoverLoading = true
            discoverNextCursor = nil
            discoverHasMore = true
            let page = try await wallpaperService.fetchWallpaperPage(
                section: .discover,
                cursor: nil,
                pageSize: discoverPageSize
            )

            if !page.items.isEmpty {
                replaceDiscoverWallpapers(with: page.items, appending: false)
                discoverNextCursor = page.nextCursor
                discoverHasMore = page.hasMore
                statusText = "已加载 Unsplash 发现壁纸"
            }
        } catch {
            statusText = "Unsplash 加载失败，已使用本地样例"
        }

        isDiscoverLoading = false
    }

    private func loadNextDiscoverPage() async {
        guard let cursor = discoverNextCursor,
              wallpaperService.provider.source == .unsplash,
              !isDiscoverLoading else {
            return
        }

        do {
            isDiscoverLoading = true
            let page = try await wallpaperService.fetchWallpaperPage(
                section: .discover,
                cursor: cursor,
                pageSize: discoverPageSize
            )

            if !page.items.isEmpty {
                replaceDiscoverWallpapers(with: page.items, appending: true)
                discoverNextCursor = page.nextCursor
                discoverHasMore = page.hasMore
            } else {
                discoverHasMore = false
            }
        } catch {
            statusText = "加载更多失败：\(error.localizedDescription)"
        }

        isDiscoverLoading = false
    }

    private func replaceDiscoverWallpapers(with discoverItems: [Wallpaper], appending: Bool) {
        let nonDiscover = wallpapers.filter { $0.section != .discover }
        let existingDiscover = appending ? wallpapers.filter { $0.section == .discover } : []
        let existingIDs = Set(existingDiscover.map(\.id))
        let deduplicatedItems = discoverItems.filter { !existingIDs.contains($0.id) }
        wallpapers = existingDiscover + deduplicatedItems + nonDiscover
    }
}
