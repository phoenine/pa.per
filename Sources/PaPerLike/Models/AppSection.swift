enum AppSection: String, CaseIterable, Identifiable, Codable {
    case discover = "发现"
    case latest = "最新"
    case portrait = "竖屏"

    var id: String { rawValue }
}
