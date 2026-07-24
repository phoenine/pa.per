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
    static let pinnedRandomWallpaper = "pinnedRandomWallpaper"
    static let randomOnlyLocalLibrary = "randomOnlyLocalLibrary"
    static let randomFrequency = "randomFrequency"
    static let lastRandomWallpaperID = "lastRandomWallpaperID"
    static let lastRandomChangeDate = "lastRandomChangeDate"
    static let syncAllDesktops = "syncAllDesktops"
    static let launchAtLogin = "launchAtLogin"
    static let language = "language"
}

enum RandomWallpaperFrequency: String, CaseIterable, Identifiable {
    case everyWake = "每次唤醒时更换"
    case hourly = "每小时更换一次"
    case daily = "每天更换一次"

    var id: String { rawValue }

    var interval: TimeInterval? {
        switch self {
        case .everyWake:
            return nil
        case .hourly:
            return 60 * 60
        case .daily:
            return 24 * 60 * 60
        }
    }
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
    @Published var storageWallpapers: [Wallpaper] = []
    @Published var hideLiuHaiScreen = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.hideLiuHaiScreen) as? Bool ?? true {
        didSet { UserDefaults.standard.set(hideLiuHaiScreen, forKey: WallpaperStoreDefaults.hideLiuHaiScreen) }
    }
    @Published var builtInScreenOnly = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.builtInScreenOnly) as? Bool ?? true {
        didSet { UserDefaults.standard.set(builtInScreenOnly, forKey: WallpaperStoreDefaults.builtInScreenOnly) }
    }
    @Published var randomWallpaper = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.randomWallpaper) as? Bool ?? false {
        didSet {
            UserDefaults.standard.set(randomWallpaper, forKey: WallpaperStoreDefaults.randomWallpaper)
            updateRandomWallpaperScheduler()
        }
    }
    @Published var pinnedRandomWallpaper = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.pinnedRandomWallpaper) as? Bool ?? true {
        didSet { UserDefaults.standard.set(pinnedRandomWallpaper, forKey: WallpaperStoreDefaults.pinnedRandomWallpaper) }
    }
    @Published var randomOnlyLocalLibrary = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.randomOnlyLocalLibrary) as? Bool ?? false {
        didSet { UserDefaults.standard.set(randomOnlyLocalLibrary, forKey: WallpaperStoreDefaults.randomOnlyLocalLibrary) }
    }
    @Published var randomFrequency = WallpaperStore.loadRandomFrequency() {
        didSet {
            UserDefaults.standard.set(randomFrequency.rawValue, forKey: WallpaperStoreDefaults.randomFrequency)
            updateRandomWallpaperScheduler()
        }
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
            reloadStorageWallpapers()
            refreshStorageUsage()
        }
    }
    @Published var statusText = ""
    @Published var loadingSections: Set<AppSection> = []
    @Published var storageUsageText = "0 KB"

    private let wallpaperService: WallpaperService
    private let fallbackWallpaperService: WallpaperService
    private let desktopManager: DesktopWallpaperManager
    private let randomScheduler = RandomWallpaperScheduler()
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
        reloadStorageWallpapers()
        refreshStorageUsage()
        Task {
            await ensureRemoteWallpapersLoaded(for: selectedSection)
        }
        updateRandomWallpaperScheduler()
    }

    static var defaultStorageFolder: URL {
        FileManager.default.urls(for: .picturesDirectory, in: .userDomainMask).first!
            .appendingPathComponent("pa.per", isDirectory: true)
    }

    var visibleWallpapers: [Wallpaper] {
        wallpapers.filter { $0.section == selectedSection }
    }

    var libraryWallpapers: [Wallpaper] {
        storageWallpapers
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
            do {
                let importedURLs = try importWallpapersToStorage(from: panel.urls)
                localWallpapers = WallpaperStore.loadStorageWallpapers(from: storageFolder)
                reloadStorageWallpapers()
                refreshStorageUsage()
                screen = .library
                statusText = "已导入 \(importedURLs.count) 张本地壁纸"
            } catch {
                statusText = "导入失败：\(error.localizedDescription)"
            }
        }
    }

    func setDesktopImage(_ wallpaper: Wallpaper, allDesktops: Bool? = nil) {
        Task {
            do {
                let fileURL = try await ImageCache(storageFolder: storageFolder).materialize(wallpaper)
                await wallpaperService.trackDownload(for: wallpaper)
                let shouldSyncAll = allDesktops ?? syncAllDesktops
                try desktopManager.setDesktopImage(
                    fileURL,
                    storageFolder: storageFolder,
                    syncAllDesktops: shouldSyncAll,
                    hideNotch: hideLiuHaiScreen,
                    builtInScreenOnly: builtInScreenOnly
                )
                reloadStorageWallpapers()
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

    func setRandomWallpaper(force: Bool = false) {
        guard force || isRandomWallpaperDue else { return }

        let candidates = randomWallpaperCandidates()
        guard let wallpaper = candidates.randomElement() else {
            statusText = randomOnlyLocalLibrary ? "壁纸库为空，无法随机换壁纸" : "暂无可随机壁纸"
            return
        }

        UserDefaults.standard.set(wallpaper.id, forKey: WallpaperStoreDefaults.lastRandomWallpaperID)
        UserDefaults.standard.set(Date(), forKey: WallpaperStoreDefaults.lastRandomChangeDate)
        setDesktopImage(wallpaper)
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

    private func importWallpapersToStorage(from urls: [URL]) throws -> [URL] {
        try FileManager.default.createDirectory(at: storageFolder, withIntermediateDirectories: true)

        var importedURLs: [URL] = []
        for sourceURL in urls where Self.supportedImageExtensions.contains(sourceURL.pathExtension.lowercased()) {
            if sourceURL.deletingLastPathComponent().standardizedFileURL.path == storageFolder.standardizedFileURL.path {
                importedURLs.append(sourceURL)
                continue
            }

            let destinationURL = uniqueStorageURL(for: sourceURL.lastPathComponent)
            try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
            importedURLs.append(destinationURL)
        }
        return importedURLs
    }

    private func uniqueStorageURL(for fileName: String) -> URL {
        let baseName = URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent
        let fileExtension = URL(fileURLWithPath: fileName).pathExtension
        var candidate = storageFolder.appendingPathComponent(fileName)
        var index = 2

        while FileManager.default.fileExists(atPath: candidate.path) {
            let nextName = fileExtension.isEmpty ? "\(baseName)-\(index)" : "\(baseName)-\(index).\(fileExtension)"
            candidate = storageFolder.appendingPathComponent(nextName)
            index += 1
        }

        return candidate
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

    private func reloadStorageWallpapers() {
        let folder = storageFolder
        Task.detached {
            let wallpapers = Self.loadStorageWallpapers(from: folder)
            await MainActor.run {
                self.storageWallpapers = wallpapers
            }
        }
    }

    private var isRandomWallpaperDue: Bool {
        guard let interval = randomFrequency.interval else { return true }
        guard let lastDate = UserDefaults.standard.object(forKey: WallpaperStoreDefaults.lastRandomChangeDate) as? Date else {
            return true
        }
        return Date().timeIntervalSince(lastDate) >= interval
    }

    private func randomWallpaperCandidates() -> [Wallpaper] {
        let localCandidates = storageWallpapers
        let remoteCandidates = pinnedRandomWallpaper
            ? wallpapers.filter { $0.section == .discover }
            : visibleWallpapers
        let sourceCandidates = randomOnlyLocalLibrary ? localCandidates : localCandidates + remoteCandidates
        let lastID = UserDefaults.standard.string(forKey: WallpaperStoreDefaults.lastRandomWallpaperID)
        let nonRepeatingCandidates = sourceCandidates.filter { $0.id != lastID }
        return nonRepeatingCandidates.isEmpty ? sourceCandidates : nonRepeatingCandidates
    }

    private func updateRandomWallpaperScheduler() {
        guard randomWallpaper else {
            randomScheduler.stop()
            return
        }

        randomScheduler.start(frequency: randomFrequency) { [weak self] in
            self?.setRandomWallpaper()
        }
    }

    private static func loadStorageFolder() -> URL {
        guard let path = UserDefaults.standard.string(forKey: WallpaperStoreDefaults.storageFolderPath),
              !path.isEmpty else {
            return defaultStorageFolder
        }
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    private static func loadRandomFrequency() -> RandomWallpaperFrequency {
        guard let rawValue = UserDefaults.standard.string(forKey: WallpaperStoreDefaults.randomFrequency),
              let frequency = RandomWallpaperFrequency(rawValue: rawValue) else {
            return .daily
        }
        return frequency
    }

    private static func loadLocalWallpapers() -> [Wallpaper] {
        let paths = UserDefaults.standard.stringArray(forKey: WallpaperStoreDefaults.localWallpaperPaths) ?? []
        return paths
            .map { URL(fileURLWithPath: $0) }
            .filter { FileManager.default.fileExists(atPath: $0.path) }
            .map(Wallpaper.local(url:))
    }

    nonisolated private static func loadStorageWallpapers(from folder: URL) -> [Wallpaper] {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return urls
            .filter { url in
                guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey]),
                      values.isRegularFile == true else {
                    return false
                }
                return supportedImageExtensions.contains(url.pathExtension.lowercased())
            }
            .sorted { lhs, rhs in
                let lhsDate = (try? lhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                let rhsDate = (try? rhs.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
                return lhsDate > rhsDate
            }
            .map(Wallpaper.local(url:))
    }

    nonisolated private static let supportedImageExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "tif", "tiff", "webp"
    ]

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
