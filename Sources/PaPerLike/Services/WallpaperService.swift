struct WallpaperService {
    let provider: WallpaperProvider

    init(provider: WallpaperProvider = WallpaperService.makeDefaultProvider()) {
        self.provider = provider
    }

    func fetchWallpapers(section: AppSection, pageSize: Int) async throws -> [Wallpaper] {
        try await provider.fetchWallpapers(section: section, cursor: nil, pageSize: pageSize).items
    }

    func trackDownload(for wallpaper: Wallpaper) async {
        await provider.trackDownload(for: wallpaper)
    }

    private static func makeDefaultProvider() -> WallpaperProvider {
        if let configuration = UnsplashConfiguration.load() {
            return UnsplashWallpaperProvider(configuration: configuration)
        }
        return StaticSampleProvider()
    }
}
