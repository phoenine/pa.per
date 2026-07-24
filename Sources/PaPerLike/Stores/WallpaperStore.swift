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

    private let wallpaperService: WallpaperService
    private let desktopManager: DesktopWallpaperManager
    private let discoverPageSize = 5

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
            await loadInitialWallpapers()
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

    private func loadInitialWallpapers() async {
        guard wallpaperService.provider.source == .unsplash else { return }

        do {
            let loaded = try await wallpaperService.fetchWallpapers(
                section: .discover,
                pageSize: discoverPageSize
            )

            if !loaded.isEmpty {
                wallpapers = loaded + StaticSampleProvider.feedSamples.filter { $0.section != .discover }
                statusText = "已加载 Unsplash 发现壁纸"
            }
        } catch {
            statusText = "Unsplash 加载失败，已使用本地样例"
        }
    }
}
