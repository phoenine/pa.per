import AppKit
import CryptoKit
import Foundation

struct ImageCache {
    let storageFolder: URL

    func materialize(_ wallpaper: Wallpaper) async throws -> URL {
        try FileManager.default.createDirectory(at: storageFolder, withIntermediateDirectories: true)

        if let localURL = wallpaper.localFileURL {
            return localURL
        }

        guard let remoteURL = wallpaper.desktopURL else {
            throw CocoaError(.fileNoSuchFile)
        }

        let key = cacheKey(for: wallpaper)
        if let cachedURL = cachedURL(for: key) {
            return cachedURL
        }

        let (downloadURL, response) = try await URLSession.shared.download(from: remoteURL)
        try validateDownloadResponse(response, remoteURL: remoteURL)

        let fileExtension = try cacheFileExtension(
            for: remoteURL,
            response: response,
            transcodesToJPEG: wallpaper.source == .customGraphQL
        )
        let targetURL = storageFolder.appendingPathComponent("\(key).\(fileExtension)")
        if FileManager.default.fileExists(atPath: targetURL.path) {
            try FileManager.default.removeItem(at: targetURL)
        }

        if wallpaper.source == .customGraphQL {
            try transcodeJPEG(from: downloadURL, to: targetURL)
            return targetURL
        }

        try FileManager.default.moveItem(at: downloadURL, to: targetURL)
        return targetURL
    }

    private func cachedURL(for key: String) -> URL? {
        Self.cacheFileExtensions
            .map { storageFolder.appendingPathComponent("\(key).\($0)") }
            .first { FileManager.default.fileExists(atPath: $0.path) }
    }

    private func validateDownloadResponse(_ response: URLResponse, remoteURL: URL) throws {
        if let httpResponse = response as? HTTPURLResponse,
           !(200..<300).contains(httpResponse.statusCode) {
            throw ImageCacheError.badHTTPStatus(httpResponse.statusCode, remoteURL)
        }

        guard let mimeType = normalizedMIMEType(response.mimeType) else {
            if Self.supportedSourceExtensions.contains(normalizedFileExtension(remoteURL.pathExtension)) {
                return
            }
            throw ImageCacheError.unsupportedImageFormat(remoteURL, nil)
        }

        guard mimeType.hasPrefix("image/") else {
            throw ImageCacheError.nonImageResponse(mimeType, remoteURL)
        }

        guard Self.fileExtensionByMIMEType[mimeType] != nil
            || Self.supportedSourceExtensions.contains(normalizedFileExtension(remoteURL.pathExtension)) else {
            throw ImageCacheError.unsupportedImageFormat(remoteURL, mimeType)
        }
    }

    private func cacheFileExtension(for remoteURL: URL, response: URLResponse, transcodesToJPEG: Bool) throws -> String {
        if transcodesToJPEG {
            return "jpg"
        }

        if let mimeType = normalizedMIMEType(response.mimeType),
           let fileExtension = Self.fileExtensionByMIMEType[mimeType] {
            return fileExtension
        }

        let fileExtension = normalizedFileExtension(remoteURL.pathExtension)
        guard Self.supportedSourceExtensions.contains(fileExtension) else {
            throw ImageCacheError.unsupportedImageFormat(remoteURL, response.mimeType)
        }
        return fileExtension
    }

    private func transcodeJPEG(from sourceURL: URL, to targetURL: URL) throws {
        guard let image = NSImage(contentsOf: sourceURL),
              let tiffData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiffData),
              let jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) else {
            throw CocoaError(.fileReadCorruptFile)
        }

        try jpegData.write(to: targetURL)
    }

    private func cacheKey(for wallpaper: Wallpaper) -> String {
        let rawKey = "\(wallpaper.source.rawValue):\(wallpaper.id):\(wallpaper.desktopURL?.absoluteString ?? "")"
        let digest = SHA256.hash(data: Data(rawKey.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func normalizedMIMEType(_ mimeType: String?) -> String? {
        mimeType?
            .split(separator: ";", maxSplits: 1)
            .first?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
    }

    private func normalizedFileExtension(_ fileExtension: String) -> String {
        let normalized = fileExtension.lowercased()
        return normalized == "jpeg" ? "jpg" : normalized
    }

    private static let fileExtensionByMIMEType = [
        "image/jpeg": "jpg",
        "image/jpg": "jpg",
        "image/png": "png",
        "image/webp": "webp",
        "image/heic": "heic",
        "image/heif": "heif",
        "image/tiff": "tiff"
    ]

    private static let supportedSourceExtensions: Set<String> = [
        "jpg", "png", "heic", "heif", "tif", "tiff", "webp"
    ]

    private static let cacheFileExtensions: [String] = [
        "jpg", "png", "webp", "heic", "heif", "tif", "tiff"
    ]
}

private enum ImageCacheError: LocalizedError {
    case badHTTPStatus(Int, URL)
    case nonImageResponse(String, URL)
    case unsupportedImageFormat(URL, String?)

    var errorDescription: String? {
        switch self {
        case .badHTTPStatus(let statusCode, let url):
            return "图片下载失败：HTTP \(statusCode)（\(url.absoluteString)）"
        case .nonImageResponse(let mimeType, let url):
            return "下载内容不是图片：\(mimeType)（\(url.absoluteString)）"
        case .unsupportedImageFormat(let url, let mimeType):
            if let mimeType {
                return "不支持的图片格式：\(mimeType)（\(url.absoluteString)）"
            }
            return "无法识别图片格式：\(url.absoluteString)"
        }
    }
}
