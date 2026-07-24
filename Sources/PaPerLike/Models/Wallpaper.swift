import Foundation

enum WallpaperSource: String, Codable {
    case unsplash
    case local
    case staticSample
    case customGraphQL
    case customJSON
}

enum WallpaperOrientation: String, Codable {
    case landscape
    case portrait
    case square
    case unknown
}

struct Wallpaper: Identifiable, Hashable, Codable {
    let id: String
    let source: WallpaperSource
    let section: AppSection
    let orientation: WallpaperOrientation

    let title: String
    let imageURL: URL?
    let thumbnailURL: URL?
    let rawImageURL: URL?
    let localFileURL: URL?

    let width: Int?
    let height: Int?
    let resolutionLabel: String
    let blurHash: String?

    let authorName: String?
    let authorUsername: String?
    let sourceName: String
    let sourceURL: URL?
    let attributionText: String

    let downloadTrackingURL: URL?
    let createdAt: Date?

    var displayURL: URL? { localFileURL ?? thumbnailURL ?? imageURL ?? rawImageURL }
    var desktopURL: URL? { localFileURL ?? rawImageURL ?? imageURL }
}

struct WallpaperPage: Codable {
    let items: [Wallpaper]
    let nextCursor: String?
    let hasMore: Bool
}

extension Wallpaper {
    static func local(url: URL) -> Wallpaper {
        Wallpaper(
            id: url.absoluteString,
            source: .local,
            section: .discover,
            orientation: .unknown,
            title: url.deletingPathExtension().lastPathComponent,
            imageURL: nil,
            thumbnailURL: nil,
            rawImageURL: nil,
            localFileURL: url,
            width: nil,
            height: nil,
            resolutionLabel: "",
            blurHash: nil,
            authorName: "Local",
            authorUsername: nil,
            sourceName: "Pictures",
            sourceURL: nil,
            attributionText: "@Local / Pictures",
            downloadTrackingURL: nil,
            createdAt: nil
        )
    }

    static func sample(
        id: String,
        title: String,
        section: AppSection,
        width: Int,
        height: Int,
        author: String,
        seed: String
    ) -> Wallpaper {
        let url = URL(string: "https://picsum.photos/seed/\(seed)/\(width)/\(height)")
        return Wallpaper(
            id: id,
            source: .staticSample,
            section: section,
            orientation: WallpaperOrientation(width: width, height: height),
            title: title,
            imageURL: url,
            thumbnailURL: url,
            rawImageURL: url,
            localFileURL: nil,
            width: width,
            height: height,
            resolutionLabel: Wallpaper.resolutionLabel(width: width),
            blurHash: nil,
            authorName: author,
            authorUsername: nil,
            sourceName: "Unsplash",
            sourceURL: nil,
            attributionText: "@\(author) / Unsplash",
            downloadTrackingURL: nil,
            createdAt: nil
        )
    }

    static func resolutionLabel(width: Int?) -> String {
        guard let width else { return "" }
        switch width {
        case 5120...:
            return "5K"
        case 3840...:
            return "4K"
        case 2560...:
            return "2.5K"
        case 1920...:
            return "HD"
        default:
            return ""
        }
    }
}

extension WallpaperOrientation {
    init(width: Int, height: Int) {
        if width > height {
            self = .landscape
        } else if height > width {
            self = .portrait
        } else {
            self = .square
        }
    }
}
