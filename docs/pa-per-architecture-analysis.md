# pa.per 架构分析与 pa.per 后续计划

本文记录对 `/Applications/pa.per.app/Contents` 的静态观察、由这些观察得到的架构推断，以及当前 `pa.per` 项目的后续实现计划。这里不会直接复用 pa.per 的私有接口或密钥，只把它作为产品形态和工程拆分的参考。

## 1. 已观察到的内容

### 1.1 Bundle 与运行形态

pa.per 是一个 macOS 菜单栏应用：

- `Info.plist` 中 `LSUIElement = true`，说明它默认不以普通 Dock 主窗口应用形态运行。
- `CFBundleDisplayName = pa.per`，版本为 `5.3.1`。
- `LSMinimumSystemVersion = 11.0`。
- `CFBundleIconFile = AppIcon`，图标资源在 `Contents/Resources/AppIcon.icns`。
- 字体资源在 `Contents/Resources/Fonts/`，包括 `Lexend-Regular.ttf`，`Info.plist` 中也声明了 `UIAppFonts` 和 `ATSApplicationFontsPath = Fonts`。

这与我们当前实现方向一致：菜单栏图标负责唤起一个固定尺寸浮窗，主要界面由 SwiftUI 承载，少量 AppKit 负责状态栏、浮窗和桌面壁纸 API。

### 1.2 资源与 UI 线索

包内资源包括：

- `AppIcon.icns`
- `Fonts/Lexend-Regular.ttf`
- `zh-Hans.lproj/Localizable.strings`
- `zh-Hant.lproj/Localizable.strings`
- `en.lproj/Localizable.strings`
- `3loading.json`
- `64785-map-pin.json`
- `Assets.car`
- `GoogleService-Info.plist`

这说明 pa.per 至少包含：

- 多语言文案。
- Lexend 字体。
- Lottie 动画资源，可能用于加载状态和位置相关动效。
- Firebase 配置文件。
- 编译后的 Asset Catalog。

从截图和本地化文案可以确认的功能包括：

- 发现 / 最新 / 竖屏 三个远程壁纸列表。
- 我的壁纸 / 导入本地壁纸。
- 设置为桌面。
- 设置到当前桌面。
- 多桌面同步。
- 隐藏刘海屏。
- 随机换壁纸。
- 登录时启动。
- 在程序坞显示图标。
- 语言切换。
- 检查更新。

### 1.3 链接框架

`otool -L` 显示 pa.per 链接了这些关键框架：

- `AppKit`
- `SwiftUI`
- `Combine`
- `CFNetwork`
- `ImageIO`
- `CoreImage`
- `QuickLookThumbnailing`
- `ServiceManagement`
- `StoreKit`
- `WebKit`
- `Sparkle`
- `sqlite3`

包内自带框架包括：

- `FirebaseAnalytics.framework`
- `GoogleAppMeasurement.framework`
- `GoogleAppMeasurementIdentitySupport.framework`
- `libswift_Concurrency.dylib`

由此可以判断：

- UI 很可能是 SwiftUI + AppKit 混合架构。
- 网络层使用系统网络能力和第三方封装。
- 图片处理与缓存依赖 `ImageIO` / `CoreImage`，本地文件缩略图可能依赖 `QuickLookThumbnailing`。
- 登录项使用 `ServiceManagement`。
- 应用更新使用 `Sparkle`。
- 可能有内购、订阅或付费能力，所以链接了 `StoreKit`。

### 1.4 后端与数据线索

二进制字符串中出现了这些明显线索：

- GraphQL endpoint: `https://paper.nsns.in/graphql`
- endpoint config: `https://paper.nsns.in/api/endpoint`
- update/feed 相关地址：
  - `https://api.appcenter.ms/v0.1/public/sparkle/apps/...`
  - `https://paper.photos/go/update`
- GraphQL 查询和 mutation 名称：
  - `PhotosQuery`
  - `RandomPhotosQuery`
  - `CheckinDeviceMutation`
  - `UpdateDeviceMutation`
  - `CreateReactionMutation`
  - `UpdateReactionMutation`
- Realm 相关符号：
  - `RealmManager`
  - `RealmSwiftObject`
  - 大量 Realm C++ / Swift 符号
- 图片与网络库痕迹：
  - `Kingfisher`
  - `ImageDownloader`
  - `Alamofire`

`GoogleService-Info.plist` 中可以看到 Firebase project 为 `paper-365fb`，storage bucket 为 `paper-365fb.appspot.com`。不过从二进制线索看，核心壁纸列表更像是来自 `paper.nsns.in` 的 GraphQL 服务，而不是直接从 Firebase Realtime Database 或 Firestore 拉取。Firebase 更可能承担分析、设备标识、消息、质量监控或历史遗留能力。

## 2. 推断的 pa.per 架构

下面是基于静态观察得到的推断，不等同于源码事实。

```mermaid
flowchart TD
    A["NSStatusItem 菜单栏入口"] --> B["AppKit 浮窗 / NSPanel"]
    B --> C["SwiftUI 主界面"]
    C --> D["Wallpaper ViewModel / Store"]
    D --> E["GraphQL API: paper.nsns.in"]
    D --> F["Realm 本地数据库"]
    D --> G["图片下载与缓存: Kingfisher"]
    D --> H["本地图片导入"]
    D --> I["桌面壁纸管理: NSWorkspace"]
    D --> J["设置存储: UserDefaults / Realm"]
    D --> K["登录项: ServiceManagement"]
    D --> L["更新: Sparkle / AppCenter feed"]
    D --> M["统计或设备记录: Firebase / GoogleAppMeasurement"]
```

### 2.1 UI 层

pa.per 的主界面是一个固定比例菜单栏浮窗，截图中接近 `280 x 642`。核心 UI 特征：

- 顶部深色栏。
- 左上角 `pa.per` logo，Lexend 风格。
- 右上角网格入口和设置入口。
- 三个 tab：`发现`、`最新`、`竖屏`。
- 图片铺满整个浮窗宽度。
- 不显示传统 macOS 滚动条，但支持鼠标滚轮和触摸板滚动。
- 图片卡片右上角有分辨率标记，例如 `5K`。
- 中间操作菜单支持 `设为桌面` 和 `设到当前桌面`。
- 下方显示来源归属，例如 `@Author / Unsplash`。

### 2.2 数据层

壁纸数据模型大概率包含：

- 远程唯一 ID。
- 分类或 tab。
- 横竖屏类型。
- 图片 URL。
- 缩略图 URL。
- 分辨率，例如 `5K`。
- 宽高。
- 作者名称。
- 来源，例如 `Unsplash`。
- 作者或照片源地址。
- 本地缓存路径。
- 是否收藏、是否已下载、用户反馈状态。

`PhotosQuery` 和 `RandomPhotosQuery` 表明远程列表至少支持正常分页和随机推荐。`latestIds` 参数说明随机列表可能会把客户端已有 ID 传给服务端，避免重复返回。

### 2.3 缓存层

Realm 的存在说明 pa.per 很可能不会每次启动都完全依赖网络，而是：

- 先读取本地缓存的壁纸元数据。
- 后台请求 GraphQL 更新。
- 新数据写入 Realm。
- 图片文件由 Kingfisher 或自定义缓存保存。
- 离线时仍可展示已缓存内容。

### 2.4 桌面壁纸层

macOS 设置桌面壁纸通常使用：

- `NSWorkspace.shared.setDesktopImageURL(_:for:options:)`
- `NSScreen.screens`
- 当前桌面和所有桌面的区分逻辑。

截图中的两级操作说明 pa.per 明确区分：

- `设为桌面`：更像同步设置到所有桌面或遵循“同步壁纸到所有桌面”的设置。
- `设到当前桌面`：只设置当前屏幕 / 当前 Space。

Space 级别的壁纸控制在 macOS 上有限，真实实现通常需要在用户当前可见屏幕范围内尽量模拟。我们当前版本应先稳定实现“当前屏幕”和“所有屏幕”，再评估是否需要更复杂的 Space 适配。

## 3. 当前 pa.per 的状态

当前项目已经具备基础壳：

- SwiftUI 主界面。
- AppKit `NSStatusItem` 菜单栏入口。
- AppKit `NSPanel` 浮窗。
- 固定尺寸 `280 x 642`。
- Lexend 字体和 pa.per 图标资源。
- 三个远程列表 tab。
- 我的壁纸页。
- 设置页。
- 本地壁纸导入。
- 设置当前桌面 / 全部桌面的基本能力。
- 隐藏滚动条但保留滚轮和触摸板滚动。
- DMG 构建脚本。

当前不足：

- 远程图片仍是样例数据，不是完整的数据服务。
- 还没有真正的数据缓存层。
- 没有独立的图片缓存和下载管理。
- 设置项仍以 UI 为主，部分功能未完全接入系统能力。
- 单文件 `main.swift` 已经偏大，需要开始拆分模块。

## 4. 建议的 pa.per 架构

为了保持实现可控，建议采用“SwiftUI 为主、AppKit 做系统桥接”的架构。

```mermaid
flowchart TD
    A["PaPerLikeApp / AppDelegate"] --> B["MenuBarController"]
    A --> C["PanelController"]
    C --> D["SwiftUI RootView"]
    D --> E["WallpaperStore"]
    E --> F["WallpaperService"]
    F --> G["RemoteWallpaperProvider"]
    F --> H["LocalWallpaperProvider"]
    E --> I["WallpaperCache"]
    E --> J["ImageCache"]
    E --> K["DesktopWallpaperManager"]
    E --> L["SettingsStore"]
    L --> M["UserDefaults"]
    K --> N["NSWorkspace"]
```

### 4.1 模块拆分

建议逐步从单文件拆成：

- `App/PaPerLikeMain.swift`
- `App/AppDelegate.swift`
- `App/MenuBarController.swift`
- `App/FloatingPanel.swift`
- `Models/Wallpaper.swift`
- `Models/AppSection.swift`
- `Stores/WallpaperStore.swift`
- `Services/WallpaperService.swift`
- `Services/RemoteWallpaperProvider.swift`
- `Services/LocalWallpaperProvider.swift`
- `Services/DesktopWallpaperManager.swift`
- `Services/ImageCache.swift`
- `Stores/SettingsStore.swift`
- `Views/RootView.swift`
- `Views/FeedView.swift`
- `Views/WallpaperTile.swift`
- `Views/SettingsView.swift`
- `Views/LibraryView.swift`
- `Support/AppMetrics.swift`
- `Support/Palette.swift`
- `Support/AppFont.swift`

这一步的目标不是重构一切，而是把系统桥接、数据服务、UI 组件拆开，避免继续在 `main.swift` 里堆功能。

### 4.2 核心模型

建议把 `Wallpaper` 扩展为：

```swift
struct Wallpaper: Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let section: AppSection
    let orientation: WallpaperOrientation
    let imageURL: URL?
    let thumbnailURL: URL?
    let localURL: URL?
    let width: Int?
    let height: Int?
    let resolutionLabel: String
    let authorName: String?
    let sourceName: String
    let sourceURL: URL?
    let attributionText: String
    let createdAt: Date?
}
```

这样可以支持 UI 中的 `5K`、作者归属、本地缓存和横竖屏筛选。

### 4.3 远程数据策略

短期先不直接依赖 pa.per 私有 GraphQL。推荐顺序：

1. 先定义 `RemoteWallpaperProvider` 协议。
2. 提供一个 `StaticSampleProvider`，保证 UI 和缓存逻辑稳定。
3. 再增加可替换的公开数据源，例如 Unsplash API 或自建 JSON/GraphQL。
4. 后续如果要做自有后端，再把 provider 换成自己的 GraphQL 服务。

协议示例：

```swift
protocol RemoteWallpaperProvider {
    func fetchPhotos(section: AppSection, cursor: String?) async throws -> WallpaperPage
    func fetchRandomPhotos(excluding ids: [String], count: Int, screens: [String]) async throws -> [Wallpaper]
}
```

### 4.4 缓存策略

短期建议使用 JSON 文件缓存，足够轻量：

- `~/Library/Application Support/pa.per/wallpapers.json`
- `~/Library/Caches/pa.per/images/`

中期再考虑 SwiftData 或 SQLite。Realm 可以做到，但对当前项目来说依赖较重，除非后续确实需要复杂查询、同步或大规模本地数据。

### 4.5 图片下载与显示

当前 SwiftUI `AsyncImage` 能支撑样例阶段，但要做成完整产品，建议增加 `ImageCache`：

- 下载远程图片到 cache 目录。
- 以 URL hash 或 wallpaper id 命名。
- 下载前先查本地缓存。
- 设置桌面时使用本地文件 URL，而不是直接把远程 URL 交给 `NSWorkspace`。
- 缓存失败时给出明确错误状态。

这样“设为桌面”会更稳定，也能离线复用已下载壁纸。

### 4.6 设置与系统能力

设置项建议分成两类：

- 纯配置：语言、壁纸库路径、随机换壁纸开关、随机频率、多桌面同步。
- 系统能力：登录时启动、Dock 图标显示、隐藏刘海屏、设置桌面。

实现优先级：

1. `UserDefaults` 持久化所有开关和路径。
2. `ServiceManagement` 接入登录时启动。
3. Dock 图标显示通过 `NSApp.setActivationPolicy(...)` 控制。
4. 随机换壁纸使用 `Timer` 或后台 task，在 app 存活时工作。
5. 隐藏刘海屏需要先明确产品行为：是生成带顶部黑边的图片，还是只针对 UI 显示做遮挡。

## 5. 分阶段计划

### 阶段 1：稳定现有体验

- 保持 `280 x 642` 浮窗比例。
- 继续修正主界面像素细节：右侧铺满、无滚动条、卡片 overlay、字号、颜色。
- 确保菜单栏图标、Finder 打开、主窗口唤起都稳定。
- 设置页所有可折叠区域可正常展开 / 收起。
- 设置为桌面和设置到当前桌面明确可用。

### 阶段 2：模块拆分

- 把当前 `main.swift` 拆成 App、Views、Models、Services、Stores。
- 保持功能不变，只做结构整理。
- 拆分后重新构建 DMG 并验证菜单栏与主窗口。

### 阶段 3：本地持久化

- 增加 `SettingsStore`，使用 `UserDefaults` 保存设置。
- 增加 `WallpaperCache`，保存壁纸元数据 JSON。
- 增加 `ImageCache`，缓存远程图片到本地。
- 设置桌面时优先使用本地缓存文件。

### 阶段 4：远程数据源

- 定义 `RemoteWallpaperProvider`。
- 保留 `StaticSampleProvider` 作为 fallback。
- 增加公开数据源或自建数据源。
- 支持分页、随机推荐、横竖屏筛选、来源归属和分辨率标签。

### 阶段 5：产品功能补齐

- 随机换壁纸。
- 登录时启动。
- Dock 图标显示切换。
- 多语言。
- 更新检查。
- 本地壁纸库管理。
- 错误提示与空状态。

## 6. 待验证问题

- pa.per 的 GraphQL schema 具体字段结构尚未完整确认。
- `FirebaseAnalytics` 是否实际启用需要运行时网络或日志验证；`GoogleService-Info.plist` 中存在 Firebase 配置，但 `IS_ANALYTICS_ENABLED = false`。
- `StoreKit` 的用途可能是付费、订阅、捐赠或历史遗留，需要进一步观察 UI 和二进制符号。
- `WebKit` 的用途可能是登录、关于页、Unsplash 链接、更新页或嵌入网页。
- “设到当前桌面”在不同 macOS 版本和多 Space 环境下的真实行为需要实机验证。
- “隐藏刘海屏”到底是修改壁纸像素，还是通过显示区域选择规避刘海，需要进一步验证。

## 7. 当前推荐下一步

下一步建议先做阶段 2 的模块拆分。理由是现在 UI 细节已经接近目标，但 `main.swift` 承载了 AppKit 壳、SwiftUI 视图、状态管理和系统能力，继续叠加缓存、远程数据和随机换壁纸会让修改风险变高。

拆分时应保持行为不变：

- 不改浮窗尺寸。
- 不改视觉细节。
- 不改 DMG 构建方式。
- 不引入外部依赖。
- 只把已有类型移动到清晰文件中。

拆分完成并验证通过后，再进入缓存和远程数据层。
