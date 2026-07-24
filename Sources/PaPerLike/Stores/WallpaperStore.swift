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
    @Published var launchAtLogin = false
    @Published var language = "简体中文"
    @Published var storageFolder = WallpaperStore.defaultStorageFolder
    @Published var statusText = ""
    @Published var isDiscoverLoading = false

    private let wallpaperService: WallpaperService
    private let fallbackWallpaperService: WallpaperService
    private let desktopManager: DesktopWallpaperManager
    private let pageSize = 30
    private var nextCursorBySection: [AppSection: String] = [:]
    private var hasMoreBySection: [AppSection: Bool] = Dictionary(
        uniqueKeysWithValues: AppSection.allCases.map { ($0, true) }
    )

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
        self.fallbackWallpaperService = WallpaperService(provider: WallpaperService.makeFallbackProvider())
        self.desktopManager = desktopManager
        Task {
            await reloadRemoteWallpapers()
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
            await reloadRemoteWallpapers()
        }
    }

    func loadMoreDiscoverWallpapersIfNeeded(current wallpaper: Wallpaper) {
        let section = selectedSection
        guard wallpaper.section == section,
              wallpaperService.provider.source != .staticSample,
              hasMoreBySection[section] == true,
              !isDiscoverLoading else {
            return
        }

        let sectionWallpapers = wallpapers.filter { $0.section == section }
        guard let index = sectionWallpapers.firstIndex(where: { $0.id == wallpaper.id }),
              index >= max(sectionWallpapers.count - 8, 0) else {
            return
        }

        Task {
            await loadNextPage(for: section)
        }
    }

    private func reloadRemoteWallpapers() async {
        guard wallpaperService.provider.source != .staticSample else { return }
        guard !isDiscoverLoading else { return }

        isDiscoverLoading = true
        nextCursorBySection.removeAll()
        hasMoreBySection = Dictionary(uniqueKeysWithValues: AppSection.allCases.map { ($0, true) })

        var loadedAnyRemoteSection = false
        for section in AppSection.allCases {
            if await reloadSection(section, using: wallpaperService) {
                loadedAnyRemoteSection = true
            } else {
                _ = await reloadSection(section, using: fallbackWallpaperService)
            }
        }

        statusText = loadedAnyRemoteSection ? "已加载 paper.nsns.in 壁纸" : "远程加载失败，已使用本地样例"
        isDiscoverLoading = false
    }

    private func reloadSection(_ section: AppSection, using service: WallpaperService) async -> Bool {
        do {
            let page = try await service.fetchWallpaperPage(
                section: section,
                cursor: nil,
                pageSize: pageSize
            )

            if !page.items.isEmpty {
                replaceWallpapers(in: section, with: page.items, appending: false)
                nextCursorBySection[section] = page.nextCursor
                hasMoreBySection[section] = page.hasMore
                return true
            }
        } catch {
            return false
        }
        return false
    }

    private func loadNextPage(for section: AppSection) async {
        guard let cursor = nextCursorBySection[section],
              wallpaperService.provider.source != .staticSample,
              !isDiscoverLoading else {
            return
        }

        do {
            isDiscoverLoading = true
            let page = try await wallpaperService.fetchWallpaperPage(
                section: section,
                cursor: cursor,
                pageSize: pageSize
            )

            if !page.items.isEmpty {
                replaceWallpapers(in: section, with: page.items, appending: true)
                nextCursorBySection[section] = page.nextCursor
                hasMoreBySection[section] = page.hasMore
            } else {
                hasMoreBySection[section] = false
            }
        } catch {
            statusText = "加载更多失败：\(error.localizedDescription)"
        }

        isDiscoverLoading = false
    }

    private func replaceWallpapers(in section: AppSection, with sectionItems: [Wallpaper], appending: Bool) {
        let otherSections = wallpapers.filter { $0.section != section }
        let existingSectionItems = appending ? wallpapers.filter { $0.section == section } : []
        let existingIDs = Set(existingSectionItems.map(\.id))
        let deduplicatedItems = sectionItems.filter { !existingIDs.contains($0.id) }
        wallpapers = existingSectionItems + deduplicatedItems + otherSections
    }
}
