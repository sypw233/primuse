# SkeuoUI

iOS 5（2011 年）拟物风格的音乐 App 组件库，为 [Primuse](../README.md) 换皮而做，也可以单独拿走用在任何 SwiftUI 工程里。

只做外观与手感，不带任何业务逻辑：不碰播放器、不碰数据库、不读网络。全部组件加起来不到 1000 行，无第三方依赖，支持 iOS 17+。

## 安装

在 `project.yml` 里加本地包：

```yaml
packages:
  SkeuoUI:
    path: SkeuoUI

targets:
  Primuse:
    dependencies:
      - package: SkeuoUI
```

## 三十秒上手

```swift
import SkeuoUI

struct LibraryScreen: View {
    @State private var query = ""
    @State private var tab = 2

    var body: some View {
        VStack(spacing: 0) {
            SkeuoNavigationBar(title: "歌曲") { SkeuoBackButton() } trailing: { SkeuoButton("导入") {} }

            SkeuoSearchStrip { SkeuoSearchField(text: $query) }

            SkeuoList {
                SkeuoListSection("A") {
                    SkeuoListRow(title: "Aurora Field", detail: "5 首", showsChevron: true) {}
                }
                SkeuoListRow(title: "Ferry Song", detail: "3:41", isPlaying: true, showsSeparator: false) {}
            }

            SkeuoMiniPlayerBar(title: "Ferry Song", artist: "The Coastline", isPlaying: true)
            SkeuoTabBar(selection: $tab, items: [
                SkeuoTabItem(title: "播放列表", systemImage: "music.note.list"),
                SkeuoTabItem(title: "艺人", systemImage: "person.fill"),
                SkeuoTabItem(title: "歌曲", systemImage: "music.note"),
                SkeuoTabItem(title: "专辑", systemImage: "opticaldisc"),
                SkeuoTabItem(title: "更多", systemImage: "ellipsis")
            ])
        }
    }
}
```

## 组件清单

| 文件 | 内容 |
|---|---|
| `SkeuoTheme.swift` | `SkeuoMetrics` 尺寸、`SkeuoColor` 颜色、`SkeuoFont` 字体、`SkeuoSurface` 渐变 |
| `SkeuoBevel.swift` | `.skeuoBevel()` 斜面、`.skeuoGloss()` 亮面、`.skeuoInset()` 内凹、`.skeuoHairline()` 1px 亮线 |
| `SkeuoList.swift` | `SkeuoList` / `SkeuoListSection` / `SkeuoListRow` / `SkeuoIndexRail` |
| `SkeuoControls.swift` | `SkeuoButton` / `SkeuoSearchField` / `SkeuoSearchStrip` / `SkeuoStarRating` / `SkeuoSegmentedControl` / `SkeuoSwitch` / `SkeuoStepper` |
| `SkeuoBars.swift` | `SkeuoNavigationBar` / `SkeuoBackButton` / `SkeuoTabBar` / `SkeuoMiniPlayerBar` |
| `SkeuoProgress.swift` | `SkeuoSlider` / `SkeuoProgressBar` / `SkeuoVolumeBar` / `SkeuoTransportBand` |
| `SkeuoAlbums.swift` | `SkeuoAlbum` / `SkeuoArtworkPlaceholder` / `SkeuoAlbumGrid` / `SkeuoCoverFlow` |
| `SkeuoGallery.swift` | `SkeuoGalleryView`：一屏看完全部组件 |

## 三条规矩

1. **尺寸只来自 `SkeuoMetrics`**：页面里不写裸数字，行高永远是 44、标签栏永远是 49。
2. **按下要立刻有反馈**：列表行手指按下就整行变蓝，不等抬手；按钮按下缩到 0.96。iOS 5 的手感来自这个「即时」。
3. **蓝色只有一个**：`SkeuoColor.accent`。要跟随主题就改它的来源，不要在页面里自己调蓝。

## 可交互参考实现

[`SkeuoDemo`](../SkeuoDemo) 不是静态展厅，而是一个能点、能播、能拖进度条的五标签播放器：歌曲列表、搜索、专辑网格、Cover Flow、迷你条、正在播放页都用这套组件拼出来。看效果先跑它：

```bash
cd SkeuoDemo && xcodegen generate
xcodebuild -project SkeuoDemo.xcodeproj -scheme SkeuoDemo \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' build
```

## 与 Primuse 的对接

见 [`Docs/SkeuoUI-Migration-Plan.md`](../Docs/SkeuoUI-Migration-Plan.md) 与 [`Docs/SkeuoUI-Integration.md`](../Docs/SkeuoUI-Integration.md)：五批改造、播放状态桥接、开关式回滚。

## 设计稿

`Docs/Design/` 下有四张定稿（歌曲列表、正在播放、更多控制、专辑网格）与一张组件规范板，均按 402×874 pt 设计。
