import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case simplifiedChinese = "简体中文"
    case english = "English"

    var id: String { rawValue }

    static func from(_ value: String) -> AppLanguage {
        AppLanguage(rawValue: value) ?? .simplifiedChinese
    }
}

struct AppStrings {
    let language: AppLanguage

    init(language: String) {
        self.language = AppLanguage.from(language)
    }

    var isEnglish: Bool {
        language == .english
    }

    var discover: String { isEnglish ? "Discover" : "发现" }
    var latest: String { isEnglish ? "Latest" : "最新" }
    var portrait: String { isEnglish ? "Portrait" : "竖屏" }
    var myWallpapers: String { isEnglish ? "My Wallpapers" : "我的壁纸" }
    var settings: String { isEnglish ? "Settings" : "设置" }
    var adaptNotch: String { isEnglish ? "Adapt Notch" : "适配刘海屏" }
    var builtInDisplayOnly: String { isEnglish ? "Built-in Display Only" : "仅用于内置显示屏" }
    var automaticWallpaper: String { isEnglish ? "Auto Change Wallpaper" : "自动更换壁纸" }
    var preferDiscoverWallpapers: String { isEnglish ? "Prefer Discover Wallpapers" : "优先使用发现页壁纸" }
    var onlyMyWallpapers: String { isEnglish ? "Only My Wallpapers" : "仅使用我的壁纸" }
    var storageLocation: String { isEnglish ? "Wallpaper Library" : "壁纸库位置" }
    var choose: String { isEnglish ? "Choose" : "选择" }
    var storageUsagePrefix: String { isEnglish ? "Library size" : "壁纸库占用" }
    var importLocalWallpapers: String { isEnglish ? "Import Local Wallpapers" : "导入本地壁纸" }
    var syncAllDesktops: String { isEnglish ? "Sync to All Desktops" : "同步到所有桌面" }
    var launchAtLogin: String { isEnglish ? "Launch at Login" : "开机登录时启动" }
    var languageTitle: String { isEnglish ? "Language" : "语言" }
    var brandTagline: String { isEnglish ? "pa.per Elegant Wallpapers" : "pa.per 优雅壁纸" }
    var quit: String { isEnglish ? "Quit pa.per" : "退出 pa.per" }
    var about: String { isEnglish ? "About" : "关于我们" }
    var setDesktop: String { isEnglish ? "Set as Desktop" : "设为桌面" }
    var setCurrentDesktop: String { isEnglish ? "Set Current Desktop" : "设到当前桌面" }
    var wallpaperHelp: String { isEnglish ? "Set Wallpaper" : "设置壁纸" }
    var refreshCurrent: String { isEnglish ? "Refresh Current" : "刷新当前" }
    var openPaPer: String { isEnglish ? "Open pa.per Wallpapers" : "打开 pa.per 壁纸" }
    var showPaPer: String { isEnglish ? "Show pa.per" : "显示 pa.per" }
    var emptyLocalRandom: String { isEnglish ? "Wallpaper library is empty" : "壁纸库为空，无法随机换壁纸" }
    var emptyRandom: String { isEnglish ? "No wallpapers available" : "暂无可随机壁纸" }
    var storageUpdated: String { isEnglish ? "Wallpaper library location updated" : "壁纸库存储位置已更新" }
    var importedPrefix: String { isEnglish ? "Imported" : "已导入" }
    var importedSuffix: String { isEnglish ? "local wallpapers" : "张本地壁纸" }
    var importFailed: String { isEnglish ? "Import failed" : "导入失败" }
    var desktopSet: String { isEnglish ? "Desktop updated" : "已设置为桌面" }
    var currentDesktopSet: String { isEnglish ? "Current desktop updated" : "已设置当前桌面" }
    var setFailed: String { isEnglish ? "Set failed" : "设置失败" }
    var loadFailedFallback: String { isEnglish ? "failed, using local samples" : "加载失败，已使用本地样例" }
    var loadMoreFailed: String { isEnglish ? "Load more failed" : "加载更多失败" }
    var launchAtLoginFailed: String { isEnglish ? "Launch at login failed" : "登录启动设置失败" }

    func title(for section: AppSection) -> String {
        switch section {
        case .discover:
            return discover
        case .latest:
            return latest
        case .portrait:
            return portrait
        }
    }

    func title(for frequency: RandomWallpaperFrequency) -> String {
        switch frequency {
        case .everyWake:
            return isEnglish ? "Change on Wake" : "每次唤醒时更换"
        case .hourly:
            return isEnglish ? "Every Hour" : "每小时更换一次"
        case .daily:
            return isEnglish ? "Daily" : "每日更换一次"
        }
    }
}
