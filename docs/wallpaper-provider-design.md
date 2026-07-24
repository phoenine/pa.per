# 壁纸数据源抽象与 Unsplash Provider 设计说明

本文用于指导 `pa.per` 后续数据层开发。目标是：第一版先用 Unsplash API 验证真实远程图片体验，但代码结构必须允许后续平滑替换为自建 GraphQL 或 JSON 服务。

## 1. 设计目标

- UI 不直接依赖 Unsplash、GraphQL 或任何具体后端。
- 第一版可接入 Unsplash API，用于开发、自用和体验验证。
- 正式产品版本可以切换到自建后端，不大改 SwiftUI 界面。
- 保留 Unsplash 合规所需字段：作者、来源、来源链接、download tracking URL。
- 壁纸设置必须使用本地缓存文件，避免直接依赖远程 URL。
- 列表、缓存、下载、设置桌面分别独立，避免所有逻辑继续堆在 `WallpaperStore`。

## 2. Unsplash 使用边界

Unsplash API 可以作为第一版 provider，但必须按“可替换的数据源”处理。

### 2.1 适合使用的场景

- 本地开发。
- UI 和交互验证。
- 小规模自用。
- 验证远程分页、图片加载、分辨率标签、来源归属、设置壁纸流程。

### 2.2 不适合直接承担的场景

- 公开发布后直接把 Unsplash 免费 API 当生产后端。
- 在 macOS 客户端内硬编码 Access Key。
- 做一个完全以浏览 Unsplash 图片为核心的公开壁纸应用。
- 绕过 Unsplash 的 hotlink、attribution 或 download tracking 要求。

### 2.3 必须遵守的约束

根据 Unsplash 官方文档，第一版实现需要遵守这些规则：

- Demo 模式默认限制为每小时 50 次 API 请求；Production 需要申请。
- 图片展示应使用 API 返回的 `urls.*` 图片地址。
- 使用动态裁剪或缩放时，应保留返回 URL 中的 `ixid` 参数。
- 用户触发下载语义的动作时，需要调用 `links.download_location`。
- UI 中必须展示摄影师和 Unsplash attribution。
- 客户端不能暴露 Secret Key；Access Key 也不应作为正式产品密钥硬编码在 app 内。

参考：

- [Unsplash API Documentation](https://unsplash.com/documentation)
- [Unsplash API Guidelines](https://help.unsplash.com/en/articles/2511245-unsplash-api-guidelines)
- [When should I apply for a higher rate limit?](https://help.unsplash.com/en/articles/3887917-when-should-i-apply-for-a-higher-rate-limit)
- [Guideline: Hotlinking Images](https://help.unsplash.com/en/articles/2511271-guideline-hotlinking-images)

## 3. 总体架构

```mermaid
flowchart TD
    A["SwiftUI Views"] --> B["WallpaperStore"]
    B --> C["WallpaperService"]
    C --> D["WallpaperProvider Protocol"]
    D --> E["UnsplashWallpaperProvider"]
    D --> F["StaticSampleProvider"]
    D --> G["GraphQLWallpaperProvider"]
    D --> H["JSONWallpaperProvider"]
    B --> I["WallpaperMetadataCache"]
    B --> J["ImageCache"]
    B --> K["DesktopWallpaperManager"]
    K --> L["NSWorkspace"]
    B --> M["SettingsStore"]
```

核心原则：

- `WallpaperStore` 只负责界面状态、列表状态、加载状态和用户动作编排。
- `WallpaperService` 负责根据当前配置选择 provider，并统一处理分页、缓存、错误映射。
- `WallpaperProvider` 只负责拉取远程或本地元数据。
- `ImageCache` 负责把远程图片保存成可用于桌面壁纸的本地文件。
- `DesktopWallpaperManager` 只负责调用 macOS 桌面壁纸 API。

## 4. 核心数据模型

### 4.1 Wallpaper

建议把当前 `Wallpaper` 扩展成稳定的跨数据源模型：

```swift
struct Wallpaper: Identifiable, Hashable, Codable {
    let id: String
    let source: WallpaperSource
    let section: AppSection
    let orientation: WallpaperOrientation

    let title: String
    let imageURL: URL?
    let thumbnailURL: URL?
    let rawImageURL: URL?
    let localFileURL: URL?

    let width: Int?
    let height: Int?
    let resolutionLabel: String
    let blurHash: String?

    let authorName: String?
    let authorUsername: String?
    let sourceName: String
    let sourceURL: URL?
    let attributionText: String

    let downloadTrackingURL: URL?
    let createdAt: Date?
}
```

### 4.2 WallpaperSource

```swift
enum WallpaperSource: String, Codable {
    case unsplash
    case local
    case staticSample
    case customGraphQL
    case customJSON
}
```

### 4.3 WallpaperOrientation

```swift
enum WallpaperOrientation: String, Codable {
    case landscape
    case portrait
    case square
    case unknown
}
```

### 4.4 WallpaperPage

```swift
struct WallpaperPage: Codable {
    let items: [Wallpaper]
    let nextCursor: String?
    let hasMore: Bool
}
```

Unsplash 使用 page/per_page 分页，自建 GraphQL 可以使用 cursor 分页。对上层统一暴露 `nextCursor`，Unsplash provider 内部把 page 转成字符串 cursor。

## 5. Provider 协议

```swift
protocol WallpaperProvider {
    var source: WallpaperSource { get }

    func fetchWallpapers(
        section: AppSection,
        cursor: String?,
        pageSize: Int
    ) async throws -> WallpaperPage

    func fetchRandomWallpapers(
        excluding ids: [String],
        count: Int,
        orientation: WallpaperOrientation?
    ) async throws -> [Wallpaper]

    func trackDownload(for wallpaper: Wallpaper) async
}
```

说明：

- `fetchWallpapers` 支持发现、最新、竖屏等 tab。
- `fetchRandomWallpapers` 支持后续随机换壁纸。
- `trackDownload` 默认可以是空实现；Unsplash provider 必须调用 `downloadTrackingURL`。
- provider 不能直接设置桌面，也不能直接修改 SwiftUI 状态。

## 6. UnsplashWallpaperProvider 设计

### 6.1 配置

```swift
struct UnsplashConfiguration {
    let accessKey: String
    let baseURL: URL = URL(string: "https://api.unsplash.com")!
    let acceptVersion: String = "v1"
    let defaultPageSize: Int = 10
}
```

开发阶段可以先从本地配置读取 Access Key：

- 环境变量：`UNSPLASH_ACCESS_KEY`
- 或本地未提交文件：`Config/Secrets.local.json`

正式版不应把密钥写死在客户端。生产阶段应改成：

- 客户端请求自建 API。
- 自建 API 代管 Unsplash key。
- 自建 API 返回统一 `Wallpaper` JSON。

### 6.2 Endpoint 映射

发现页：

- 可先使用 `/photos`
- 参数：`page`、`per_page`、`order_by=popular` 或默认排序

最新页：

- 使用 `/photos`
- 参数：`order_by=latest`

竖屏页：

- 可使用 `/search/photos`
- 参数：`orientation=portrait`
- query 可以先使用 `wallpaper`、`nature`、`architecture` 等候选关键词

随机换壁纸：

- 使用 `/photos/random`
- 参数：`count`、`orientation`

### 6.3 字段映射

Unsplash photo object 到 `Wallpaper`：

- `id` -> `id`
- `urls.raw` -> `rawImageURL`
- `urls.regular` -> 列表展示 `imageURL`
- `urls.small` -> `thumbnailURL`
- `width` / `height` -> `width` / `height`
- `blur_hash` -> `blurHash`
- `user.name` -> `authorName`
- `user.username` -> `authorUsername`
- `links.html` -> `sourceURL`
- `links.download_location` -> `downloadTrackingURL`
- `sourceName` 固定为 `Unsplash`
- `attributionText` 格式：`@{authorName} / Unsplash`

`resolutionLabel` 不应简单固定写死 `5K`。建议先按宽度计算：

- `width >= 5120` -> `5K`
- `width >= 3840` -> `4K`
- `width >= 2560` -> `2.5K`
- `width >= 1920` -> `HD`
- 其他 -> 空字符串或原始宽度

### 6.4 图片 URL 策略

列表展示：

- 使用 `urls.regular` 或 `urls.raw` 拼接 `w=560`、`h=320`、`fit=crop`、`auto=format`。
- 必须保留 `ixid` 参数。
- 由于主窗口宽度约 280pt，Retina 下 560px 宽度足够列表显示。

设置桌面：

- 不直接使用列表图片。
- 使用 `rawImageURL` 构造接近屏幕分辨率的 URL。
- 下载到本地缓存目录。
- 调用 `trackDownload(for:)`。
- 再把本地文件交给 `DesktopWallpaperManager`。

## 7. 自建后端替换方案

后续自建服务建议先做 JSON API，成熟后再考虑 GraphQL。

### 7.1 JSON API 第一版

```text
GET /v1/wallpapers?section=discover&cursor=...&limit=20
GET /v1/wallpapers/random?count=1&orientation=landscape
POST /v1/wallpapers/{id}/download
POST /v1/devices/checkin
POST /v1/reactions
```

返回结构直接对齐客户端 `WallpaperPage`：

```json
{
  "items": [
    {
      "id": "abc",
      "source": "unsplash",
      "section": "discover",
      "orientation": "landscape",
      "imageURL": "https://...",
      "thumbnailURL": "https://...",
      "rawImageURL": "https://...",
      "width": 5120,
      "height": 2880,
      "resolutionLabel": "5K",
      "authorName": "Author",
      "sourceName": "Unsplash",
      "sourceURL": "https://...",
      "attributionText": "@Author / Unsplash",
      "downloadTrackingURL": null
    }
  ],
  "nextCursor": "next",
  "hasMore": true
}
```

### 7.2 GraphQL 后续版

当字段和功能稳定后，可以提供 GraphQL：

```graphql
query Wallpapers($section: WallpaperSection!, $cursor: String, $limit: Int!) {
  wallpapers(section: $section, cursor: $cursor, limit: $limit) {
    items {
      id
      source
      section
      orientation
      imageURL
      thumbnailURL
      rawImageURL
      width
      height
      resolutionLabel
      authorName
      sourceName
      sourceURL
      attributionText
    }
    nextCursor
    hasMore
  }
}
```

客户端只新增 `GraphQLWallpaperProvider`，不改 `WallpaperStore` 和 UI。

## 8. 缓存设计

### 8.1 元数据缓存

路径：

```text
~/Library/Application Support/pa.per/wallpapers.json
```

缓存内容：

- 每个 section 的最近列表。
- 最后刷新时间。
- next cursor。
- 已导入本地壁纸。
- 用户收藏或 reaction 状态。

策略：

- 启动时先加载缓存，立即显示 UI。
- 后台刷新 provider。
- 刷新成功后写入缓存并更新 UI。
- 刷新失败时保留旧数据并显示轻量错误状态。

### 8.2 图片缓存

路径：

```text
~/Library/Caches/pa.per/images/
```

文件命名：

```text
{source}-{wallpaperID}-{width}x{height}.jpg
```

策略：

- 列表图片和桌面原图分开缓存。
- 设置桌面前确保目标图片已下载到本地。
- 定期清理长期未访问的列表缓存。
- 被设置为桌面的图片应保留，避免系统壁纸引用文件被删除。

## 9. 设置桌面流程

```mermaid
sequenceDiagram
    participant UI as WallpaperTile
    participant Store as WallpaperStore
    participant Service as WallpaperService
    participant Cache as ImageCache
    participant Provider as WallpaperProvider
    participant Desktop as DesktopWallpaperManager

    UI->>Store: 用户点击设为桌面
    Store->>Service: resolveDesktopImage(wallpaper)
    Service->>Cache: 查找本地原图
    alt 缓存不存在
        Service->>Cache: 下载 raw image
        Service->>Provider: trackDownload(wallpaper)
    end
    Service-->>Store: 返回本地文件 URL
    Store->>Desktop: 设置当前桌面或所有桌面
    Desktop-->>Store: 成功或错误
    Store-->>UI: 更新状态
```

关键点：

- `trackDownload` 只在用户真实触发设置桌面或下载语义时调用。
- 下载失败不能继续设置桌面。
- 设置所有桌面和当前桌面由 UI 明确区分。

## 10. 错误处理

统一错误类型：

```swift
enum WallpaperError: LocalizedError {
    case missingAPIKey
    case rateLimited(resetAt: Date?)
    case unauthorized
    case networkUnavailable
    case invalidResponse
    case imageDownloadFailed
    case desktopSetFailed(String)
}
```

UI 表现：

- 首次加载失败：显示简短错误状态和重试按钮。
- 后台刷新失败：保留旧列表，只显示轻量状态。
- rate limit：提示“API 请求次数已用完，稍后再试”。
- 设置桌面失败：在图片卡片附近显示短暂状态。

## 11. 开发阶段计划

### 阶段 1：抽象层落地

- 新增 `WallpaperProvider` 协议。
- 新增 `WallpaperService`。
- 新增 `StaticSampleProvider`，迁移当前样例数据。
- `WallpaperStore` 改为通过 service 获取数据。
- 保持 UI 和功能不变。

### 阶段 2：Unsplash Provider

- 新增 `UnsplashWallpaperProvider`。
- 实现 `/photos`、`/search/photos`、`/photos/random`。
- 映射 Unsplash photo object 到 `Wallpaper`。
- 增加 attribution、resolutionLabel、downloadTrackingURL。
- 支持 Access Key 从本地开发配置读取。

### 阶段 3：缓存和桌面设置稳定化

- 新增 `WallpaperMetadataCache`。
- 新增 `ImageCache`。
- 设置桌面前下载原图到本地。
- 设置桌面后保留图片文件。
- 支持离线展示最近缓存。

### 阶段 4：自建 JSON Provider

- 设计并实现 `JSONWallpaperProvider`。
- 后端返回统一 `WallpaperPage`。
- 客户端通过配置切换 `unsplash` / `json` / `static`。
- 正式版本默认走自建后端。

### 阶段 5：高级能力

- 随机换壁纸。
- 收藏或 reaction。
- 多语言完整接入。
- 登录时启动。
- 更新检查。
- 自建后端统计下载和设备 checkin。

## 12. 验收标准

第一版 provider 抽象完成后，应满足：

- UI 不 import 或引用任何 Unsplash 类型。
- `WallpaperStore` 不拼接 API URL。
- 切换 provider 不需要修改 SwiftUI view。
- 无 API key 时 app 仍可使用 `StaticSampleProvider`。
- 设置桌面使用本地图片文件。
- Unsplash 图片展示有作者和来源。
- 执行设置桌面时调用 download tracking。
- DMG 构建仍可通过。

## 13. 推荐下一步

下一步先做阶段 1：抽象层落地。不要一上来接 Unsplash 网络请求。

具体顺序：

1. 先拆出 `Models/Wallpaper.swift` 和 `Models/AppSection.swift`。
2. 新增 `Services/WallpaperProvider.swift`。
3. 新增 `Services/StaticSampleProvider.swift`。
4. 新增 `Services/WallpaperService.swift`。
5. 修改 `WallpaperStore` 从 service 加载数据。
6. 构建 DMG 验证 UI 行为不变。

这一步完成后，再接 Unsplash provider，风险会小很多。
