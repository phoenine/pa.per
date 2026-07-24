protocol WallpaperProvider {
    var source: WallpaperSource { get }

    func fetchWallpapers(
        section: AppSection,
        cursor: String?,
        pageSize: Int
    ) async throws -> WallpaperPage

    func fetchRandomWallpapers(
        excluding ids: [String],
        count: Int,
        orientation: WallpaperOrientation?
    ) async throws -> [Wallpaper]

    func trackDownload(for wallpaper: Wallpaper) async
}

extension WallpaperProvider {
    func trackDownload(for wallpaper: Wallpaper) async {}
}
