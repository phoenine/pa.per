import Foundation

struct UnsplashWallpaperProvider: WallpaperProvider {
    let source: WallpaperSource = .unsplash

    private let configuration: UnsplashConfiguration
    private let session: URLSession

    init(configuration: UnsplashConfiguration, session: URLSession = .shared) {
        self.configuration = configuration
        self.session = session
    }

    func fetchWallpapers(section: AppSection, cursor: String?, pageSize: Int) async throws -> WallpaperPage {
        let page = Int(cursor ?? "1") ?? 1
        let response: [UnsplashPhoto]

        switch section {
        case .discover:
            response = try await get(
                path: "/photos",
                queryItems: [
                    URLQueryItem(name: "page", value: "\(page)"),
                    URLQueryItem(name: "per_page", value: "\(max(pageSize * 2, pageSize))"),
                    URLQueryItem(name: "order_by", value: "popular")
                ]
            )
        case .latest:
            response = try await get(
                path: "/photos",
                queryItems: [
                    URLQueryItem(name: "page", value: "\(page)"),
                    URLQueryItem(name: "per_page", value: "\(pageSize)"),
                    URLQueryItem(name: "order_by", value: "latest")
                ]
            )
        case .portrait:
            let searchResponse: UnsplashSearchResponse = try await get(
                path: "/search/photos",
                queryItems: [
                    URLQueryItem(name: "page", value: "\(page)"),
                    URLQueryItem(name: "per_page", value: "\(pageSize)"),
                    URLQueryItem(name: "query", value: "wallpaper"),
                    URLQueryItem(name: "orientation", value: "portrait")
                ]
            )
            response = searchResponse.results
        }

        let items = response
            .map { $0.wallpaper(section: section) }
            .filter { section != .discover || ($0.width ?? 0) >= 3840 || ($0.height ?? 0) >= 3840 }
            .prefix(pageSize)
        return WallpaperPage(
            items: Array(items),
            nextCursor: items.isEmpty ? nil : "\(page + 1)",
            hasMore: !items.isEmpty
        )
    }

    func fetchRandomWallpapers(
        excluding ids: [String],
        count: Int,
        orientation: WallpaperOrientation?
    ) async throws -> [Wallpaper] {
        var queryItems = [
            URLQueryItem(name: "count", value: "\(count)")
        ]

        if orientation == .portrait {
            queryItems.append(URLQueryItem(name: "orientation", value: "portrait"))
        } else if orientation == .landscape {
            queryItems.append(URLQueryItem(name: "orientation", value: "landscape"))
        }

        let photos: [UnsplashPhoto] = try await get(path: "/photos/random", queryItems: queryItems)
        let excluded = Set(ids)
        return photos
            .filter { !excluded.contains($0.id) }
            .map { $0.wallpaper(section: orientation == .portrait ? .portrait : .discover) }
    }

    func trackDownload(for wallpaper: Wallpaper) async {
        guard let url = wallpaper.downloadTrackingURL else { return }
        _ = try? await request(url: url)
    }

    private func get<T: Decodable>(path: String, queryItems: [URLQueryItem]) async throws -> T {
        var components = URLComponents(
            url: configuration.baseURL.appendingPathComponent(path),
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = queryItems

        guard let url = components?.url else {
            throw URLError(.badURL)
        }

        let data = try await request(url: url)
        return try JSONDecoder.unsplash.decode(T.self, from: data)
    }

    private func request(url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.setValue("Client-ID \(configuration.accessKey)", forHTTPHeaderField: "Authorization")
        request.setValue(configuration.acceptVersion, forHTTPHeaderField: "Accept-Version")

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}

private struct UnsplashSearchResponse: Decodable {
    let results: [UnsplashPhoto]
}

private struct UnsplashPhoto: Decodable {
    let id: String
    let width: Int?
    let height: Int?
    let blurHash: String?
    let urls: UnsplashURLs
    let links: UnsplashLinks
    let user: UnsplashUser
    let createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id
        case width
        case height
        case blurHash = "blur_hash"
        case urls
        case links
        case user
        case createdAt = "created_at"
    }

    func wallpaper(section: AppSection) -> Wallpaper {
        Wallpaper(
            id: id,
            source: .unsplash,
            section: section,
            orientation: WallpaperOrientation(width: width ?? 0, height: height ?? 0),
            title: user.name,
            imageURL: urls.raw?.unsplashImageURL(width: 560, quality: 80) ?? urls.regular,
            thumbnailURL: urls.raw?.unsplashImageURL(width: 560, quality: 80) ?? urls.small,
            rawImageURL: urls.raw?.unsplashImageURL(width: 5120, quality: 90),
            localFileURL: nil,
            width: width,
            height: height,
            resolutionLabel: Wallpaper.resolutionLabel(width: width),
            blurHash: blurHash,
            authorName: user.name,
            authorUsername: user.username,
            sourceName: "Unsplash",
            sourceURL: links.html,
            attributionText: "@\(user.name) / Unsplash",
            downloadTrackingURL: links.downloadLocation,
            createdAt: createdAt
        )
    }
}

private struct UnsplashURLs: Decodable {
    let raw: URL?
    let regular: URL?
    let small: URL?
}

private struct UnsplashLinks: Decodable {
    let html: URL?
    let downloadLocation: URL?

    enum CodingKeys: String, CodingKey {
        case html
        case downloadLocation = "download_location"
    }
}

private struct UnsplashUser: Decodable {
    let name: String
    let username: String?
}

private extension JSONDecoder {
    static var unsplash: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

private extension URL {
    func unsplashImageURL(width: Int, quality: Int) -> URL {
        guard var components = URLComponents(url: self, resolvingAgainstBaseURL: false) else {
            return self
        }

        var queryItems = components.queryItems ?? []
        queryItems.removeAll { ["w", "fit", "fm", "q"].contains($0.name) }
        queryItems.append(URLQueryItem(name: "w", value: "\(width)"))
        queryItems.append(URLQueryItem(name: "fit", value: "max"))
        queryItems.append(URLQueryItem(name: "fm", value: "jpg"))
        queryItems.append(URLQueryItem(name: "q", value: "\(quality)"))
        components.queryItems = queryItems
        return components.url ?? self
    }
}
