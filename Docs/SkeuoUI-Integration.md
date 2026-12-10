# 把 SkeuoUI 接进 Primuse 主工程

这份文档只讲**怎么接**，不改主工程现有代码。目标是让「换壳」可回滚：任何时候把开关关掉，Primuse 还是原来的 Primuse。

## 0. 已经就位的

`project.yml` 里已经加了本地包依赖：

```yaml
packages:
  SkeuoUI:
    path: SkeuoUI
```

主 target 的 dependencies 里也有 `package: SkeuoUI, product: SkeuoUI`。所以主工程可以直接 `import SkeuoUI`，不用再动工程配置。

## 1. 先接播放状态，不接界面

Skeuo 的播放页只认一个很小的快照：标题、艺人、专辑、是否在播、进度、已播/剩余、音量。Primuse 的 `AudioPlayerService` 是 `@Observable`，字段齐全：

- `currentSong: Song?`
- `isPlaying: Bool`
- `currentTime: TimeInterval`
- `duration: TimeInterval`
- `volume`（`AudioPlayerService` 的播放器属性）

写一个桥接对象，把 `@Observable` 的变化翻译成 `ObservableObject` 的 `@Published`，Skeuo 组件就不用知道 Primuse 的内部结构：

```swift
import SwiftUI
import Observation
import SkeuoUI

@MainActor
final class SkeuoPlaybackBridge: ObservableObject {
    @Published var title = ""
    @Published var artist = ""
    @Published var album = ""
    @Published var isPlaying = false
    @Published var progress: Double = 0
    @Published var elapsed = "0:00"
    @Published var remaining = "-0:00"
    /// 音量条在 iOS 5 里是系统音量，Primuse 现在用 `MPVolumeView` 承接；
    /// 桥接层先给一个只读快照，接系统音量时把它换成 `AVAudioSession.outputVolume`。
    @Published var volume: Double = 0.5

    private let service: AudioPlayerService
    private var trackingTask: Task<Void, Never>?

    init(service: AudioPlayerService) {
        self.service = service
        refresh()
        trackingTask = Task { [weak self] in
            while !Task.isCancelled {
                await withCheckedContinuation { continuation in
                    withObservationTracking {
                        _ = self?.service.currentSong
                        _ = self?.service.isPlaying
                        _ = self?.service.currentTime
                        _ = self?.service.duration
                    } onChange: {
                        continuation.resume()
                    }
                }
                self?.refresh()
            }
        }
    }

    private func refresh() {
        let song = service.currentSong
        title = song?.title ?? ""
        artist = song?.artist ?? ""
        album = song?.album ?? ""
        isPlaying = service.isPlaying
        progress = service.duration > 0 ? service.currentTime / service.duration : 0
        elapsed = Self.timecode(service.currentTime)
        remaining = "-" + Self.timecode(max(0, service.duration - service.currentTime))
        // service 没有公开 volume；这里保持快照，接系统音量时替换。
    }

    func toggle() { service.togglePlayPause() }

    func next() {
        _ = service.advanceToNextIndex(respectsRepeatOne: false)
    }

    func previous() {
        _ = service.handleRemotePreviousTrackCommand()
    }

    func seek(to progress: Double) {
        service.seek(to: progress * service.duration, startPlaying: nil)
    }

    private static func timecode(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
```

> `advanceToNextIndex` / `handleRemotePreviousTrackCommand` 是主工程现有的切歌入口；如果后续改名，只改桥接对象这一处。

## 2. 用开关挂整壳，旧界面一行不动

在 `IOSAppRootContent`（`Primuse/App/PrimuseApp.swift` 约 2739 行）里，给 `ContentView` 外面套一层：

```swift
@AppStorage("skeuoUIEnabled") private var skeuoUIEnabled = false

if skeuoUIEnabled {
    SkeuoPlayerRoot(bridge: SkeuoPlaybackBridge(service: audioPlayer))
} else {
    ContentView()
}
```

这样第一阶段就能在真机上用同一份资料库、同一个播放引擎跑 iOS 5 壳，关掉开关立刻回到原界面。等 Skeuo 壳稳定后，再把默认值改成 `true`。

## 3. 分五批换，不一次性替换

| 批次 | 换什么 | 不动什么 |
| --- | --- | --- |
| 1 | 外层：`SkeuoNavigationBar` + `SkeuoTabBar` + `SkeuoMiniPlayerBar` | 各标签页内部 |
| 2 | 歌曲列表：`SkeuoList` + `SkeuoListRow` + `SkeuoIndexRail` | 排序、筛选、批量选择逻辑 |
| 3 | 正在播放：`SkeuoNavigationBar(artist:title:album:)` + `SkeuoProgressBar` + `SkeuoTransportBand` + `SkeuoVolumeBar` | `PlayerOverlayMount` 的挂载/休眠 |
| 4 | 专辑与 Cover Flow：`SkeuoAlbumGrid`、`SkeuoCoverFlow` | 封面加载与缓存 |
| 5 | 设置、空状态、搜索 | 设置目录与搜索索引 |

每批只替换视图层，数据仍走原来的 `MusicLibrary` / `AudioPlayerService`。一批不通过（截图或真机交互），开关退回上一批。

## 4. 三条不能破的规矩

1. 尺寸、颜色、字体只从 `SkeuoTheme` 取，视图里不写裸数值。
2. 按下反馈必须是当帧的：整行变 `SkeuoColor.accent`，不要等异步状态。
3. 蓝色只有一个来源 `SkeuoColor.accent`；封面驱动主题时把 `coverDrivenAmbient` 关掉，否则强调色会漂。

## 5. 已知风险

- **iOS 26 的底部附件**：`ContentView.playerAwareTabRoot` 有三套系统版本分支，直接换 `TabView` 会碰 `TabViewBottomAccessory` 和 `minimalBottomChrome`。所以第一批只做「整壳替换」，不碰 `TabView` 内部结构。
- **深色模式**：Skeuo 是固定浅色拟物，接入时锁 `.preferredColorScheme(.light)`，避免系统深色把白底变黑。
- **播放页状态同步**：Skeuo 播放页只订阅桥接对象，不自己持有播放器；挂载/卸载不能影响 `PlayerOverlayMount` 的休眠逻辑。
- **构建验证**：Linux 只能 `swiftc -parse`，真正的类型检查要靠 macOS CI。主工程接入后，在 `Skeuo UI Verify` 之外再加一个 `xcodebuild build` 的 job，只构建 iOS 主 target，不跑测试。

## 6. 回滚

- 关开关：`skeuoUIEnabled = false`。
- 删代码：只删 `SkeuoPlayerRoot` 的挂载点和 `SkeuoPlaybackBridge`，`SkeuoUI` 包与 `SkeuoDemo` 可以留着当组件文档。
