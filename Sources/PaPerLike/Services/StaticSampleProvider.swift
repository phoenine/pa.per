struct StaticSampleProvider: WallpaperProvider {
    let source: WallpaperSource = .staticSample

    func fetchWallpapers(section: AppSection, cursor: String?, pageSize: Int?) async throws -> WallpaperPage {
        WallpaperPage(
            items: Self.feedSamples.filter { $0.section == section },
            nextCursor: nil,
            hasMore: false
        )
    }

    static let feedSamples: [Wallpaper] = [
        .sample(id: "forest-sofa", title: "绿夜沙发", section: .discover, width: 900, height: 600, author: "Bernardo Lorena Ponte", seed: "forest-sofa"),
        .sample(id: "black-bike", title: "午夜摩托", section: .discover, width: 900, height: 600, author: "Raymond Klavins", seed: "black-bike"),
        .sample(id: "ocean-line", title: "海浪航线", section: .discover, width: 900, height: 600, author: "Jeremy Bishop", seed: "ocean-line"),
        .sample(id: "shop-window", title: "街角橱窗", section: .discover, width: 900, height: 600, author: "Annie Spratt", seed: "shop-window"),
        .sample(id: "green-frog", title: "叶上青蛙", section: .latest, width: 900, height: 600, author: "Jack Hamilton", seed: "green-frog"),
        .sample(id: "snow-portrait", title: "雪中肖像", section: .latest, width: 900, height: 600, author: "Tamara Bellis", seed: "snow-portrait"),
        .sample(id: "hummingbird", title: "蜂鸟", section: .latest, width: 900, height: 600, author: "James Wainscoat", seed: "hummingbird"),
        .sample(id: "iceberg", title: "冰山", section: .latest, width: 900, height: 600, author: "Annie Spratt", seed: "iceberg"),
        .sample(id: "vertical-lake", title: "竖屏湖面", section: .portrait, width: 720, height: 1280, author: "Jason Leung", seed: "vertical-lake"),
        .sample(id: "vertical-city", title: "竖屏城市", section: .portrait, width: 720, height: 1280, author: "Erol Ahmed", seed: "vertical-city"),
        .sample(id: "vertical-rock", title: "竖屏山石", section: .portrait, width: 720, height: 1280, author: "Samuel Ferrara", seed: "vertical-rock")
    ]

}
