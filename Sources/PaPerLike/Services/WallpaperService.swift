struct WallpaperService {
    let provider: WallpaperProvider

    init(provider: WallpaperProvider = WallpaperService.makeDefaultProvider()) {
        self.provider = provider
    }

    func fetchWallpaperPage(section: AppSection, cursor: String?, pageSize: Int) async throws -> WallpaperPage {
        let providerPageSize = provider.supportsClientPageSize ? pageSize : nil
        return try await provider.fetchWallpapers(section: section, cursor: cursor, pageSize: providerPageSize)
    }

    func fetchWallpapers(section: AppSection, pageSize: Int) async throws -> [Wallpaper] {
        try await fetchWallpaperPage(section: section, cursor: nil, pageSize: pageSize).items
    }

    func trackDownload(for wallpaper: Wallpaper) async {
        await provider.trackDownload(for: wallpaper)
    }

    private static func makeDefaultProvider() -> WallpaperProvider {
        PaperGraphQLWallpaperProvider()
    }

    static func makeFallbackProvider() -> WallpaperProvider {
        if let configuration = UnsplashConfiguration.load() {
            return UnsplashWallpaperProvider(configuration: configuration)
        }
        return StaticSampleProvider()
    }
}
