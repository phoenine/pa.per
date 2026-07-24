protocol WallpaperProvider {
    var source: WallpaperSource { get }
    var supportsClientPageSize: Bool { get }

    func fetchWallpapers(
        section: AppSection,
        cursor: String?,
        pageSize: Int?
    ) async throws -> WallpaperPage

    func trackDownload(for wallpaper: Wallpaper) async
}

extension WallpaperProvider {
    var supportsClientPageSize: Bool { true }

    func trackDownload(for wallpaper: Wallpaper) async {}
}
