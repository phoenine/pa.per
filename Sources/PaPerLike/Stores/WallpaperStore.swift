import AppKit
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

private enum WallpaperStoreDefaults {
    static let localWallpaperPaths = "localWallpaperPaths"
    static let storageFolderPath = "storageFolderPath"
    static let hideLiuHaiScreen = "hideLiuHaiScreen"
    static let builtInScreenOnly = "builtInScreenOnly"
    static let randomWallpaper = "randomWallpaper"
    static let syncAllDesktops = "syncAllDesktops"
    static let launchAtLogin = "launchAtLogin"
    static let language = "language"
}

@MainActor
final class WallpaperStore: ObservableObject {
    @Published var selectedSection: AppSection = .discover {
        didSet {
            guard oldValue != selectedSection else { return }
            Task {
                await ensureRemoteWallpapersLoaded(for: selectedSection)
            }
        }
    }
    @Published var screen: Screen = .feed
    @Published var wallpapers: [Wallpaper] = StaticSampleProvider.feedSamples
    @Published var localWallpapers: [Wallpaper] = WallpaperStore.loadLocalWallpapers() {
        didSet { saveLocalWallpapers() }
    }
    @Published var hideLiuHaiScreen = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.hideLiuHaiScreen) as? Bool ?? true {
        didSet { UserDefaults.standard.set(hideLiuHaiScreen, forKey: WallpaperStoreDefaults.hideLiuHaiScreen) }
    }
    @Published var builtInScreenOnly = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.builtInScreenOnly) as? Bool ?? true {
        didSet { UserDefaults.standard.set(builtInScreenOnly, forKey: WallpaperStoreDefaults.builtInScreenOnly) }
    }
    @Published var randomWallpaper = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.randomWallpaper) as? Bool ?? false {
        didSet { UserDefaults.standard.set(randomWallpaper, forKey: WallpaperStoreDefaults.randomWallpaper) }
    }
    @Published var syncAllDesktops = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.syncAllDesktops) as? Bool ?? true {
        didSet { UserDefaults.standard.set(syncAllDesktops, forKey: WallpaperStoreDefaults.syncAllDesktops) }
    }
    @Published var launchAtLogin = WallpaperStore.loadLaunchAtLogin() {
        didSet {
            UserDefaults.standard.set(launchAtLogin, forKey: WallpaperStoreDefaults.launchAtLogin)
            updateLaunchAtLoginRegistration()
        }
    }
    @Published var language = UserDefaults.standard.string(forKey: WallpaperStoreDefaults.language) ?? "简体中文" {
        didSet { UserDefaults.standard.set(language, forKey: WallpaperStoreDefaults.language) }
    }
    @Published var storageFolder = WallpaperStore.loadStorageFolder() {
        didSet {
            UserDefaults.standard.set(storageFolder.path, forKey: WallpaperStoreDefaults.storageFolderPath)
            refreshStorageUsage()
        }
    }
    @Published var statusText = ""
    @Published var loadingSections: Set<AppSection> = []
    @Published var storageUsageText = "0 KB"

    private let wallpaperService: WallpaperService
    private let fallbackWallpaperService: WallpaperService
    private let desktopManager: DesktopWallpaperManager
    private let pageSize = 30
    private var nextCursorBySection: [AppSection: String] = [:]
    private var hasMoreBySection: [AppSection: Bool] = Dictionary(
        uniqueKeysWithValues: AppSection.allCases.map { ($0, true) }
    )
    private var remoteLoadedSections: Set<AppSection> = []
    private var isUpdatingLaunchAtLoginRegistration = false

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
        refreshStorageUsage()
        Task {
            await ensureRemoteWallpapersLoaded(for: selectedSection)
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

    func isLoading(_ section: AppSection) -> Bool {
        loadingSections.contains(section)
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
            let existingIDs = Set(localWallpapers.map(\.id))
            let newWallpapers = imported.filter { !existingIDs.contains($0.id) }
            localWallpapers.append(contentsOf: newWallpapers)
            screen = .library
            statusText = "已导入 \(newWallpapers.count) 张本地壁纸"
        }
    }

    func setDesktopImage(_ wallpaper: Wallpaper, allDesktops: Bool? = nil) {
        Task {
            do {
                let fileURL = try await ImageCache(storageFolder: storageFolder).materialize(wallpaper)
                await wallpaperService.trackDownload(for: wallpaper)
                let shouldSyncAll = allDesktops ?? syncAllDesktops
                try desktopManager.setDesktopImage(fileURL, syncAllDesktops: shouldSyncAll)
                refreshStorageUsage()
                statusText = shouldSyncAll ? "已设置为桌面" : "已设置当前桌面"
            } catch {
                statusText = "设置失败：\(error.localizedDescription)"
            }
        }
    }

    func refreshSelectedSectionWallpapers() {
        let section = selectedSection
        guard !loadingSections.contains(section) else { return }
        Task {
            await reloadSection(section, using: wallpaperService, force: true)
        }
    }

    func loadMoreDiscoverWallpapersIfNeeded(current wallpaper: Wallpaper) {
        let section = selectedSection
        guard wallpaper.section == section,
              wallpaperService.provider.source != .staticSample,
              hasMoreBySection[section] == true,
              !loadingSections.contains(section) else {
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

    private func ensureRemoteWallpapersLoaded(for section: AppSection) async {
        guard wallpaperService.provider.source != .staticSample else { return }
        guard !remoteLoadedSections.contains(section),
              !loadingSections.contains(section) else { return }

        await reloadSection(section, using: wallpaperService, force: false)
    }

    @discardableResult
    private func reloadSection(_ section: AppSection, using service: WallpaperService, force: Bool) async -> Bool {
        guard force || !remoteLoadedSections.contains(section) else { return true }

        setLoading(true, for: section)
        if force {
            nextCursorBySection[section] = nil
            hasMoreBySection[section] = true
        }

        defer {
            setLoading(false, for: section)
        }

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
                if service.provider.source == wallpaperService.provider.source {
                    remoteLoadedSections.insert(section)
                }
                return true
            }
        } catch {
            if service.provider.source == wallpaperService.provider.source,
               await reloadSection(section, using: fallbackWallpaperService, force: true) {
                return true
            }
            statusText = "\(section.rawValue) 加载失败，已使用本地样例"
        }
        return false
    }

    private func loadNextPage(for section: AppSection) async {
        guard let cursor = nextCursorBySection[section],
              wallpaperService.provider.source != .staticSample,
              !loadingSections.contains(section) else {
            return
        }

        setLoading(true, for: section)
        defer {
            setLoading(false, for: section)
        }

        do {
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
    }

    private func replaceWallpapers(in section: AppSection, with sectionItems: [Wallpaper], appending: Bool) {
        let otherSections = wallpapers.filter { $0.section != section }
        let existingSectionItems = appending ? wallpapers.filter { $0.section == section } : []
        let existingIDs = Set(existingSectionItems.map(\.id))
        let deduplicatedItems = sectionItems.filter { !existingIDs.contains($0.id) }
        wallpapers = existingSectionItems + deduplicatedItems + otherSections
    }

    private func setLoading(_ loading: Bool, for section: AppSection) {
        var nextLoadingSections = loadingSections
        if loading {
            nextLoadingSections.insert(section)
        } else {
            nextLoadingSections.remove(section)
        }
        loadingSections = nextLoadingSections
    }

    private func saveLocalWallpapers() {
        let paths = localWallpapers.compactMap(\.localFileURL?.path)
        UserDefaults.standard.set(paths, forKey: WallpaperStoreDefaults.localWallpaperPaths)
    }

    private func refreshStorageUsage() {
        let folder = storageFolder
        Task.detached {
            let bytes = Self.folderSize(at: folder)
            let formatted = Self.formatBytes(bytes)
            await MainActor.run {
                self.storageUsageText = formatted
            }
        }
    }

    private static func loadStorageFolder() -> URL {
        guard let path = UserDefaults.standard.string(forKey: WallpaperStoreDefaults.storageFolderPath),
              !path.isEmpty else {
            return defaultStorageFolder
        }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private static func loadLocalWallpapers() -> [Wallpaper] {
        let paths = UserDefaults.standard.stringArray(forKey: WallpaperStoreDefaults.localWallpaperPaths) ?? []
        return paths
            .map { URL(fileURLWithPath: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
            .map(Wallpaper.local(url:))
    }

    private static func loadLaunchAtLogin() -> Bool {
        if #available(macOS 13.0, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return UserDefaults.standard.object(forKey: WallpaperStoreDefaults.launchAtLogin) as? Bool ?? false
    }

    private func updateLaunchAtLoginRegistration() {
        guard #available(macOS 13.0, *) else { return }
        guard !isUpdatingLaunchAtLoginRegistration else { return }

        isUpdatingLaunchAtLoginRegistration = true
        defer { isUpdatingLaunchAtLoginRegistration = false }
        do {
            if launchAtLogin {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            statusText = "登录启动设置失败：\(error.localizedDescription)"
        }
    }

    nonisolated private static func folderSize(at url: URL) -> Int64 {
        guard let enumerator = FileManager.default.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey],
            options: [.skipsHiddenFiles]
        ) else {
            return 0
        }

        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileAllocatedSizeKey, .totalFileAllocatedSizeKey]),
                  values.isRegularFile == true else {
                continue
            }
            total += Int64(values.totalFileAllocatedSize ?? values.fileAllocatedSize ?? 0)
        }
        return total
    }

    nonisolated private static func formatBytes(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
}
