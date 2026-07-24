import AppKit

struct DesktopWallpaperManager {
    func setDesktopImage(_ fileURL: URL, syncAllDesktops: Bool) throws {
        let screens = syncAllDesktops ? NSScreen.screens : [NSScreen.main].compactMap { $0 }
        for screen in screens {
            try NSWorkspace.shared.setDesktopImageURL(fileURL, for: screen, options: [:])
        }
    }
}
