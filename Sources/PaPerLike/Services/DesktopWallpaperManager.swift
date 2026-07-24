import AppKit
import CryptoKit
import Darwin

enum DesktopWallpaperError: LocalizedError {
    case createRenderFolderFailed(URL, Error)
    case createRenderBitmapFailed(NSSize)
    case encodeRenderFailed(URL)
    case saveRenderFailed(URL, Error)
    case applyDesktopFailed(String, URL, Error)

    var errorDescription: String? {
        switch self {
        case .createRenderFolderFailed(let url, let error):
            return "无法创建刘海屏壁纸缓存目录：\(url.path)（\(error.localizedDescription)）"
        case .createRenderBitmapFailed(let size):
            return "无法创建刘海屏壁纸画布：\(Int(size.width))x\(Int(size.height))"
        case .encodeRenderFailed(let url):
            return "无法编码刘海屏壁纸：\(url.path)"
        case .saveRenderFailed(let url, let error):
            return "无法保存刘海屏壁纸：\(url.path)（\(error.localizedDescription)）"
        case .applyDesktopFailed(let screenName, let url, let error):
            return "\(screenName) 设置桌面失败：\(url.path)（\(error.localizedDescription)）"
        }
    }
}

struct DesktopWallpaperManager {
    private let machineModelIdentifier = MachineModel.identifier

    func setDesktopImage(
        _ fileURL: URL,
        storageFolder: URL,
        syncAllDesktops: Bool,
        hideNotch: Bool,
        builtInScreenOnly: Bool
    ) throws {
        let screens = syncAllDesktops ? NSScreen.screens : [NSScreen.main].compactMap { $0 }
        for screen in screens {
            let finalURL = try preparedWallpaperURL(
                sourceURL: fileURL,
                storageFolder: storageFolder,
                screen: screen,
                hideNotch: hideNotch && shouldHideNotch(on: screen, builtInScreenOnly: builtInScreenOnly)
            )
            do {
                try NSWorkspace.shared.setDesktopImageURL(finalURL, for: screen, options: [:])
            } catch {
                throw DesktopWallpaperError.applyDesktopFailed(screen.localizedName, finalURL, error)
            }
        }
    }

    private func preparedWallpaperURL(
        sourceURL: URL,
        storageFolder: URL,
        screen: NSScreen,
        hideNotch: Bool
    ) throws -> URL {
        guard hideNotch else { return sourceURL }

        let renderedFolder = storageFolder.appendingPathComponent(".rendered", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: renderedFolder, withIntermediateDirectories: true)
        } catch {
            throw DesktopWallpaperError.createRenderFolderFailed(renderedFolder, error)
        }

        let pixelSize = pixelSize(for: screen)
        let cacheKey = renderCacheKey(sourceURL: sourceURL, pixelSize: pixelSize, notchHeight: notchHeightPixels(for: screen))
        let targetURL = renderedFolder.appendingPathComponent("\(cacheKey).jpg")
        if FileManager.default.fileExists(atPath: targetURL.path) {
            return targetURL
        }

        try renderNotchHiddenWallpaper(sourceURL: sourceURL, targetURL: targetURL, pixelSize: pixelSize, screen: screen)
        return targetURL
    }

    private func renderNotchHiddenWallpaper(
        sourceURL: URL,
        targetURL: URL,
        pixelSize: NSSize,
        screen: NSScreen
    ) throws {
        guard let sourceImage = NSImage(contentsOf: sourceURL),
              sourceImage.size.width > 0,
              sourceImage.size.height > 0 else {
            throw CocoaError(.fileReadCorruptFile)
        }

        let pixelWidth = max(Int(pixelSize.width.rounded(.up)), 1)
        let pixelHeight = max(Int(pixelSize.height.rounded(.up)), 1)
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: pixelWidth,
            pixelsHigh: pixelHeight,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        ) else {
            throw DesktopWallpaperError.createRenderBitmapFailed(pixelSize)
        }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        defer {
            NSGraphicsContext.restoreGraphicsState()
        }

        let outputRect = NSRect(x: 0, y: 0, width: pixelWidth, height: pixelHeight)
        let notchHeight = min(notchHeightPixels(for: screen), outputRect.height)
        let contentRect = NSRect(
            x: outputRect.minX,
            y: outputRect.minY,
            width: outputRect.width,
            height: max(outputRect.height - notchHeight, 1)
        )

        NSColor.black.setFill()
        outputRect.fill()

        let sourceAspect = sourceImage.size.width / sourceImage.size.height
        let targetAspect = contentRect.width / contentRect.height
        let drawSize: NSSize
        if sourceAspect > targetAspect {
            drawSize = NSSize(width: contentRect.height * sourceAspect, height: contentRect.height)
        } else {
            drawSize = NSSize(width: contentRect.width, height: contentRect.width / sourceAspect)
        }

        let drawRect = NSRect(
            x: contentRect.minX + (contentRect.width - drawSize.width) / 2,
            y: contentRect.minY + (contentRect.height - drawSize.height) / 2,
            width: drawSize.width,
            height: drawSize.height
        )
        sourceImage.draw(in: drawRect, from: .zero, operation: .copy, fraction: 1)

        NSColor.black.setFill()
        NSRect(
            x: 0,
            y: outputRect.height - notchHeight,
            width: outputRect.width,
            height: notchHeight
        ).fill()

        guard let jpegData = bitmap.representation(using: .jpeg, properties: [.compressionFactor: 0.92]) else {
            throw DesktopWallpaperError.encodeRenderFailed(targetURL)
        }
        do {
            try jpegData.write(to: targetURL, options: .atomic)
        } catch {
            throw DesktopWallpaperError.saveRenderFailed(targetURL, error)
        }
    }

    private func shouldHideNotch(on screen: NSScreen, builtInScreenOnly: Bool) -> Bool {
        guard builtInScreenOnly else { return true }

        let screenName = screen.localizedName.lowercased()
        return screenName.contains("built-in")
            || screenName.contains("内建")
            || screenName.contains("内置")
            || screenName.contains("liquid retina")
            || screenName.contains("retina")
            || screenName.contains("color lcd")
    }

    private func pixelSize(for screen: NSScreen) -> NSSize {
        let scale = screen.backingScaleFactor
        return NSSize(width: screen.frame.width * scale, height: screen.frame.height * scale)
    }

    private func notchHeightPixels(for screen: NSScreen) -> CGFloat {
        let scale = screen.backingScaleFactor
        let topInset = max(0, screen.frame.maxY - screen.visibleFrame.maxY)
        if topInset > 0 {
            return topInset * scale
        }

        if #available(macOS 12.0, *) {
            let safeTopInset = screen.safeAreaInsets.top
            if safeTopInset > 0 {
                return safeTopInset * scale
            }
        }

        return fallbackMenuBarHeightPoints(for: screen) * scale
    }

    private func renderCacheKey(sourceURL: URL, pixelSize: NSSize, notchHeight: CGFloat) -> String {
        let rawKey = "v3:\(machineModelIdentifier):\(screenScaleKey(pixelSize)):\(sourceURL.path):notch-\(notchHeight)"
        let digest = SHA256.hash(data: Data(rawKey.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func screenScaleKey(_ pixelSize: NSSize) -> String {
        "\(Int(pixelSize.width.rounded()))x\(Int(pixelSize.height.rounded()))"
    }

    private func fallbackMenuBarHeightPoints(for screen: NSScreen) -> CGFloat {
        let name = screen.localizedName.lowercased()
        if name.contains("built-in") || name.contains("liquid retina") || name.contains("retina") {
            return 37
        }
        return 24
    }
}

private enum MachineModel {
    static var identifier: String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        guard size > 0 else { return "unknown-mac" }

        var model = [CChar](repeating: 0, count: size)
        let result = sysctlbyname("hw.model", &model, &size, nil, 0)
        guard result == 0 else { return "unknown-mac" }

        return String(cString: model)
    }
}
