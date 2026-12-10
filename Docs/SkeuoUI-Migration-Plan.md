# Primuse → iOS 5 拟物皮：UI 迁移方案

> 目标：保留 Primuse 的播放引擎、曲库、同步、CarPlay、小组件等全部能力，只把**外观与手感**换成 2011 年
> iOS 5 音乐 App 那一套（亮面导航栏、白底文字列表、蓝色已填充滑块、五格标签栏、Cover Flow）。
> 交付物是一个可反复调用的组件库 `SkeuoUI`（SwiftPM），页面只做拼装，不再各写各的样式。

## 一、先看现状（勘查结论）

| 项 | 事实 | 对迁移的意义 |
|---|---|---|
| 体量 | `Primuse/` 下 497 个文件 `import SwiftUI`，全仓 3579 个 Swift 文件 | 不能整仓重写，只能做「壳层替换 + 样式注入」 |
| 入口 | `Primuse/Views/ContentView.swift` 第 1627 行起是 `TabView`，四个 `Tab`：首页 / 资料库 / 搜索 / 设置 | 标签栏是第一个要换的壳 |
| 主题 | `Primuse/Services/ThemeColorSettings.swift` + `ThemeService.swift`，强调色跟随封面、可自定义 | 拟物皮必须**关掉跟随封面**，否则蓝色滑块会变成任意颜色 |
| 组件 | `Primuse/Views/Components/` 已有 80+ 个可复用视图（`AlbumCardView`、`CoverArtView`、`LibraryIndexRail`、`PlayerActivityBar`、`CoverFlowBackdrop`…） | 这些是**可复用资产**，拟物皮只替换它们的描边/底色/字体 |
| 播放页 | `Primuse/Views/NowPlaying/` 下十余种播放页变体（Immersive / AppleMusic / Audiobook…） | 拟物皮新增一种 `SkeuoNowPlayingView`，与现有变体并列，不动老的 |
| 资源 | `Resources/`、`Resources-iOS/`、`IconDesign/` | 图标沿用 SF Symbols，不引入手绘位图 |
| 构建 | `project.yml`（XcodeGen），部署目标 iOS 18 / 26 | SwiftPM 包作为本地 package 依赖加入即可 |

## 二、迁移原则

1. **只换皮，不动骨**：`PrimuseKit`、播放器、数据库、同步、CarPlay 一行不改。所有改动集中在 `Views/` 与新增的 `SkeuoUI/`。
2. **组件优先**：页面里不出现裸的 `Color(red:green:blue:)`、不出现手写 `frame(height: 44)`。尺寸/颜色/字体只能来自 `SkeuoMetrics` / `SkeuoColor` / `SkeuoFont`。
3. **可开关**：加一个 `UiStyle` 枚举（`.modern` / `.skeuo`），默认 `.skeuo`，出问题一行改回 `.modern`。
4. **可灰度**：五个改造面分批合入，每批都能单独跑起来、单独回退。
5. **可走查**：每批都产出真机截图 + 与官方手册的并排对照图，作为下一批的基线。

## 三、组件库 `SkeuoUI`

```
SkeuoUI/
├── Package.swift                     iOS 17+，无第三方依赖
└── Sources/SkeuoUI/
    ├── SkeuoTheme.swift              尺寸 / 颜色 / 字体 / 渐变（唯一数据源）
    ├── SkeuoBevel.swift              斜面、亮面、内凹、1px 亮线四个修饰器
    ├── SkeuoList.swift               列表容器、分组、行（含按下变蓝）、A–Z 索引条
    ├── SkeuoControls.swift           按钮、搜索框、搜索条、五星、分段控件、开关
    ├── SkeuoBars.swift               导航栏、标签栏、迷你播放条
    ├── SkeuoProgress.swift           滑块（搓擦/音量共用）、进度条、控制带
    ├── SkeuoAlbums.swift             专辑模型、占位封面、两列网格、Cover Flow
    └── SkeuoGallery.swift            组件展厅（一屏看全部组件）
```

### 关键 token

| 名称 | 值 | 依据 |
|---|---|---|
| 导航栏高 | 44 | 官方手册量测 |
| 标签栏高 | 49 | 官方手册量测 |
| 列表行高 | 44 | 官方手册量测 |
| 分组标题高 | 22 | 官方手册量测 |
| 控制带高 | 46 | 官方手册量测 |
| 音量区高 | 44 | 官方手册量测 |
| 滑块槽高 / 圆钮直径 | 9 / 23 | 官方手册量测 |
| 强调蓝 | `#0078FF` | 取色后按新屏对比度微调 |
| 行按下蓝 | `#005CD9 → #0A52C9` 渐变 | 取色自曲目列表按下态 |

### API 一览（页面只调这些）

```swift
SkeuoNavigationBar(title:artist:album:leading:trailing:)
SkeuoList { SkeuoListSection("A") { SkeuoListRow(title:detail:isPlaying:isDark:showsChevron:action:) } }
SkeuoIndexRail(letters:onSelect:)
SkeuoButton(_:systemImage:kind:isEnabled:action:)       // .glass / .blue / .dark / .icon
SkeuoSearchField(text:placeholder:)  · SkeuoSearchStrip { }
SkeuoStarRating(rating:)
SkeuoSegmentedControl(selection:titles:)  · SkeuoSwitch(isOn:)
SkeuoTabBar(selection:items:onReselect:)  · SkeuoMiniPlayerBar(...)
SkeuoSlider(value:isEnabled:trackHeight:knobDiameter:onEditingChanged:)
SkeuoProgressBar(progress:elapsed:remaining:isLive:)  · SkeuoVolumeBar(volume:)
SkeuoTransportBand(isPlaying:onPrevious:onPlayPause:onNext:onAirPlay:)
SkeuoAlbumGrid(albums:columns:onSelect:)  · SkeuoCoverFlow(albums:selection:onPlay:)
```

## 四、分五批改造（每批独立可回退）

### 第 1 批：壳层（标签栏 + 导航栏）

- 落点：`Primuse/Views/ContentView.swift`（`TabView` 段）
- 做法：`.skeuo` 下用 `SkeuoTabBar` + 自绘顶栏替换系统 `TabView` 外观；`tabItem` 仍走原逻辑（含搜索角色）。
- 验收：五个标签图标与文字、选中高亮块、点击当前标签滚回顶部；安全区底部横条不遮挡。

### 第 2 批：资料库列表（改造面最大）

- 落点：`Primuse/Views/Library/LibraryView+Catalog.swift`、`AlbumGridView.swift`、`ArtistListView.swift`、`LibraryOrganizationViews.swift`
- 做法：`List` 换成 `SkeuoList` + `SkeuoListRow`；右侧字母条换成 `SkeuoIndexRail`；专辑页换 `SkeuoAlbumGrid`。
- 复用：`CachedArtworkView` 继续供图，只把圆角/描边换成 2pt 直角 + 细白边。
- 验收：行高 44、分组标题 22、按下整行变蓝、正在播那一行蓝色 + 小喇叭。

### 第 3 批：播放页

- 落点：新增 `Primuse/Views/NowPlaying/SkeuoNowPlayingView.swift`，在播放页工厂里注册成一种 `PlayerStyle`。
- 组成：`SkeuoNavigationBar`（艺人/歌名/专辑三行）→ 通宽封面 → 折叠面板（`1 of N` + `SkeuoProgressBar` + 四枚图标）→ `SkeuoTransportBand` → `SkeuoVolumeBar`。
- 复用：`AVPlayer` / 引擎事件、`NowPlayingController` 的远程控制、封面缓存全部不动；只订阅已有状态。
- 验收：与官方手册并排看不出差异；封面通宽无黑边；搓擦条拖动时时间跟着走。

### 第 4 批：迷你条与 Cover Flow

- 落点：`Primuse/Views/Components/PlayerActivityBar.swift`、`CoverFlowBackdrop.swift`
- 做法：迷你条换 `SkeuoMiniPlayerBar`；Cover Flow 用 `SkeuoCoverFlow` 的透视 + 倒影 + 吸附，替换现有 backdrop 的视觉层（手势与索引绑定沿用原实现）。
- 验收：封面互相压住、松手吸附、点中间那张开播。

### 第 5 批：设置页与细节

- 落点：`Primuse/Views/Settings/*`、`Views/Components/EmptyStateView.swift`
- 做法：`Form` 换 `SkeuoList` 分组；开关换 `SkeuoSwitch`；分段换 `SkeuoSegmentedControl`；空状态换白底 + 灰字说明。
- 验收：所有开关、分段、按钮在拟物皮下都能点到、都有按下反馈。

## 五、与现有主题系统对接

```swift
// 拟物皮固定浅色，强调色只从 ThemeColorSettings 取「用户固定色」，
// 关掉「跟随封面」——否则蓝色滑块会随封面变成任意颜色。
enum UiStyle { case modern, skeuo }
@MainActor
func applySkeuoAppearance() {
    ThemeColorSettings.shared.coverDrivenAmbient = false
    ThemeColorSettings.shared.mode = .fixed
    // SkeuoColor.accent 由 ThemeColorSettings.fixedColorHex 注入（见 SkeuoTheme.accent(_:)）
}
```

- 系统 `List` / `Form` 的圆角卡片在拟物皮下**必须**全部换掉，否则会露出 iOS 26 的胶囊分组，和亮面导航栏打架。
- 键盘、ActionSheet、系统弹窗保持系统外观（不硬改），只在颜色上跟随强调蓝。

## 六、可直接复用的 Primuse 资产

| 资产 | 复用方式 |
|---|---|
| `CachedArtworkView` / `CoverArtView` | 继续供图，只换外框（2pt 直角 + 细白边 + 投影） |
| `LibraryIndexRail` | 交互保留，视觉换成 `SkeuoIndexRail` 的 16pt 细条 |
| `PlayerActivityBar` | 换成 `SkeuoMiniPlayerBar`，事件回调签名不变 |
| `CoverFlowBackdrop` | 保留手势与索引，换 `SkeuoCoverFlow` 的透视参数（-32°、perspective 0.55） |
| `MarqueeText` | 直接复用：拟物皮的长歌名同样需要跑马灯 |
| `EmptyStateView` | 换配色，不改布局逻辑 |
| `ThemeService` / `ThemeColorSettings` | 只取强调色，其余全部走 `SkeuoColor` |

## 七、风险与回退

| 风险 | 处置 |
|---|---|
| 系统 API 在拟物皮下露出胶囊圆角 | 所有 `List`/`Form`/`Section` 一律换成 `SkeuoList`，CI 里加截图基线比对 |
| 深色模式把白底列表变黑 | 拟物皮锁 `.preferredColorScheme(.light)`，颜色全部写死不走语义色 |
| 封面跟随主题导致强调色漂移 | `coverDrivenAmbient = false`，强调色只取固定色 |
| 新播放页与老播放页状态不同步 | 新页面只订阅现有 `NowPlayingController`，不新建状态源 |
| 一次改太多无法定位 | 五批分别提交、分别出截图，任何一批红了就单独回退该批 |

## 八、验收标准

1. **视觉**：与官方 iOS 5 手册并排，导航栏三行标题、通宽封面、控制带四键、蓝色音量条、列表序号与蓝三角看不清差异。
2. **操作**：老 iPod 用户不看说明能上手；单手拇指可达全部主操作（标签栏、迷你条、传输键都在下方 1/3）。
3. **性能**：列表滚动 60fps 不丢帧；组件库不引入任何图片解码阻塞（封面仍走缓存）。
4. **一致性**：全站只有一套尺寸与颜色来源；页面里搜不到裸数字 `44`、`49`。
