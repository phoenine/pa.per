import Foundation

struct UnsplashConfiguration: Codable {
    let applicationID: String
    let accessKey: String
    let redirectURI: String
    let baseURL: URL
    let acceptVersion: String
    let defaultPageSize: Int

    init(
        applicationID: String,
        accessKey: String,
        redirectURI: String,
        baseURL: URL = URL(string: "https://api.unsplash.com")!,
        acceptVersion: String = "v1",
        defaultPageSize: Int = 10
    ) {
        self.applicationID = applicationID
        self.accessKey = accessKey
        self.redirectURI = redirectURI
        self.baseURL = baseURL
        self.acceptVersion = acceptVersion
        self.defaultPageSize = defaultPageSize
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.applicationID = try container.decode(String.self, forKey: .applicationID)
        self.accessKey = try container.decode(String.self, forKey: .accessKey)
        self.redirectURI = try container.decodeIfPresent(String.self, forKey: .redirectURI) ?? "urn:ietf:wg:oauth:2.0:oob"
        self.baseURL = try container.decodeIfPresent(URL.self, forKey: .baseURL) ?? URL(string: "https://api.unsplash.com")!
        self.acceptVersion = try container.decodeIfPresent(String.self, forKey: .acceptVersion) ?? "v1"
        self.defaultPageSize = try container.decodeIfPresent(Int.self, forKey: .defaultPageSize) ?? 10
    }

    static func load() -> UnsplashConfiguration? {
        if let accessKey = ProcessInfo.processInfo.environment["UNSPLASH_ACCESS_KEY"], !accessKey.isEmpty {
            return UnsplashConfiguration(
                applicationID: ProcessInfo.processInfo.environment["UNSPLASH_APPLICATION_ID"] ?? "",
                accessKey: accessKey,
                redirectURI: ProcessInfo.processInfo.environment["UNSPLASH_REDIRECT_URI"] ?? "urn:ietf:wg:oauth:2.0:oob"
            )
        }

        guard let url = Bundle.main.url(forResource: "Unsplash.local", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }

        do {
            return try JSONDecoder().decode(UnsplashConfiguration.self, from: data)
        } catch {
            NSLog("Failed to decode Unsplash.local.json: \(error)")
            return nil
        }
    }
}
