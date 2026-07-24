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

        let targetURL = storageFolder.appendingPathComponent("\(cacheKey(for: wallpaper)).jpg")
        if FileManager.default.fileExists(atPath: targetURL.path) {
            return targetURL
        }

        let (downloadURL, _) = try await URLSession.shared.download(from: remoteURL)
        if FileManager.default.fileExists(atPath: targetURL.path) {
            try FileManager.default.removeItem(at: targetURL)
        }

        if wallpaper.source == .customGraphQL,
           let image = NSImage(contentsOf: downloadURL),
           let tiffData = image.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiffData),
           let jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) {
            try jpegData.write(to: targetURL)
            return targetURL
        }

        try FileManager.default.moveItem(at: downloadURL, to: targetURL)
        return targetURL
    }

    private func cacheKey(for wallpaper: Wallpaper) -> String {
        let rawKey = "\(wallpaper.source.rawValue):\(wallpaper.id):\(wallpaper.desktopURL?.absoluteString ?? "")"
        let digest = SHA256.hash(data: Data(rawKey.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}
