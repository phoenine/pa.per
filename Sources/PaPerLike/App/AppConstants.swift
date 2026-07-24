import AppKit
import SwiftUI

enum AppInfo {
    static var version: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
        return "v\(value?.isEmpty == false ? value! : "1.0.0")"
    }

    static var buildDate: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "PaPerBuildDate") as? String
        return value?.isEmpty == false ? value! : "20260724"
    }
}

enum AppMetrics {
    static let panelWidth: CGFloat = 280
    static let panelHeight: CGFloat = 642
    static let panelSize = NSSize(width: panelWidth, height: panelHeight)
    static let cornerRadius: CGFloat = 10
    static let hiddenScrollerWidth: CGFloat = 18
}

enum Palette {
    static let panel = Color(red: 0.12, green: 0.12, blue: 0.12)
    static let card = Color(red: 0.17, green: 0.19, blue: 0.25)
    static let muted = Color.white.opacity(0.5)
    static let text = Color.white.opacity(0.88)
    static let blue = Color(red: 0.22, green: 0.52, blue: 0.92)
}

enum AppFont {
    static func lexend(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom("Lexend", size: max(size - 1, 1)).weight(weight)
    }
}
