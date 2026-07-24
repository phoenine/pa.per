import Foundation

struct PaperGraphQLWallpaperProvider: WallpaperProvider {
    let source: WallpaperSource = .customGraphQL

    private let endpoint = URL(string: "https://paper.nsns.in/graphql")!
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchWallpapers(section: AppSection, cursor: String?, pageSize: Int) async throws -> WallpaperPage {
        let response: GraphQLResponse<PhotosData> = try await request(
            query: Self.photosQuery,
            variables: PhotosVariables(listId: section.paperListID, after: cursor)
        )

        let photos = response.data.photos
        let items = photos.entries.map { $0.wallpaper(section: section) }
        return WallpaperPage(
            items: items,
            nextCursor: photos.after,
            hasMore: photos.after != nil
        )
    }

    func fetchRandomWallpapers(
        excluding ids: [String],
        count: Int,
        orientation: WallpaperOrientation?
    ) async throws -> [Wallpaper] {
        let section: AppSection = orientation == .portrait ? .portrait : .discover
        let page = try await fetchWallpapers(section: section, cursor: nil, pageSize: max(count * 3, count))
        let excluded = Set(ids)
        return Array(page.items.filter { !excluded.contains($0.id) }.shuffled().prefix(count))
    }

    private func request<T: Decodable, V: Encodable>(query: String, variables: V) async throws -> T {
        var urlRequest = URLRequest(url: endpoint)
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")
        urlRequest.httpBody = try JSONEncoder().encode(GraphQLRequest(query: query, variables: variables))

        let (data, response) = try await session.data(for: urlRequest)
        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(T.self, from: data)
        if let graphQLErrors = (decoded as? GraphQLResponseProtocol)?.graphQLErrors,
           !graphQLErrors.isEmpty {
            throw PaperGraphQLError.server(graphQLErrors.map(\.message).joined(separator: ", "))
        }
        return decoded
    }

    private static let photosQuery = """
    query Photos($listId: ID, $after: String) {
      photos(listId: $listId, after: $after) {
        after
        before
        entries {
          id
          source
          creator
          heading
          width
          height
          link
          urls {
            thumb
            wp
            full
            raw
          }
        }
      }
    }
    """
}

private extension AppSection {
    var paperListID: String {
        switch self {
        case .discover:
            return "2244936390884196352"
        case .latest:
            return "2416408299759992832"
        case .portrait:
            return "2245081321414066176"
        }
    }
}

private struct GraphQLRequest<V: Encodable>: Encodable {
    let query: String
    let variables: V
}

private protocol GraphQLResponseProtocol {
    var graphQLErrors: [GraphQLError]? { get }
}

private struct GraphQLResponse<T: Decodable>: Decodable, GraphQLResponseProtocol {
    let data: T
    let errors: [GraphQLError]?

    var graphQLErrors: [GraphQLError]? { errors }
}

private struct GraphQLError: Decodable {
    let message: String
}

private struct PhotosVariables: Encodable {
    let listId: String
    let after: String?
}

private struct PhotosData: Decodable {
    let photos: PaperPhotos
}

private struct PaperPhotos: Decodable {
    let after: String?
    let before: String?
    let entries: [PaperPhoto]
}

private struct PaperPhoto: Decodable {
    let id: String
    let source: String?
    let creator: String?
    let heading: String?
    let width: Int?
    let height: Int?
    let link: URL?
    let urls: PaperPhotoURLs

    func wallpaper(section: AppSection) -> Wallpaper {
        let author = creator?.isEmpty == false ? creator! : "Unknown"
        let imageURL = urls.thumb ?? urls.wp ?? urls.full
        let rawImageURL = urls.wp ?? urls.full ?? urls.raw

        return Wallpaper(
            id: id,
            source: .customGraphQL,
            section: section,
            orientation: WallpaperOrientation(width: width ?? 0, height: height ?? 0),
            title: author,
            imageURL: imageURL,
            thumbnailURL: urls.thumb ?? imageURL,
            rawImageURL: rawImageURL,
            localFileURL: nil,
            width: width,
            height: height,
            resolutionLabel: Wallpaper.resolutionLabel(width: width),
            blurHash: nil,
            authorName: author,
            authorUsername: nil,
            sourceName: source ?? "paper.nsns.in",
            sourceURL: link,
            attributionText: heading ?? "@\(author) / Unsplash",
            downloadTrackingURL: nil,
            createdAt: nil
        )
    }
}

private struct PaperPhotoURLs: Decodable {
    let thumb: URL?
    let wp: URL?
    let full: URL?
    let raw: URL?
}

private enum PaperGraphQLError: LocalizedError {
    case server(String)

    var errorDescription: String? {
        switch self {
        case .server(let message):
            return message
        }
    }
}
