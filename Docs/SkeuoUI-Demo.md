# SkeuoDemo：可交互的 iOS 5 播放器外壳

`SkeuoDemo` 不是组件展厅，而是一个能用手指走完的播放器：五个标签、搜索、歌曲列表、专辑网格、Cover Flow、迷你播放条、正在播放页，全部由 `SkeuoUI` 拼出来。数据是内存里的 10 首示例歌，但播放状态、进度、音量、切歌、切标签都是真实交互。

## 屏幕

| 屏幕 | 进入方式 | 内容 |
| --- | --- | --- |
| 歌曲 | 默认，或 `SKEUO_SCREEN=songs` | 搜索条、44pt 行、A–Z 索引条、选中行蓝色高亮 |
| 正在播放 | 点任意歌曲 / 点迷你条，或 `SKEUO_SCREEN=nowplaying` | 三行标题、通宽封面、进度条、传输带、音量条 |
| 专辑 | 标签「专辑」，或 `SKEUO_SCREEN=albums` | 两列封面网格 + Cover Flow |
| 组件展厅 | `SKEUO_SCREEN=gallery` | 所有组件的静态陈列 |

其余两个标签「播放列表」「艺人」是列表页；「更多」里可以切随机/重复，并跳到歌曲、专辑、艺人。

## 交互

- 点歌：立即播放并推入播放页。
- 播放/暂停：迷你条、传输带、系统都改同一个 `DemoPlayer.isPlaying`。
- 上一首/下一首：上一首在进度 >5% 时先回到开头，符合 iOS 音乐的习惯。
- 进度：拖动时只改本地 `scrub`，松手才写回 `progress`，不会和 0.5s 的 tick 打架。
- 音量：拖动即时改 `volume` 并重绘滑槽。
- 标签：五格，选中态是内缩的蓝色玻璃块。
- 返回：播放页下滑/点「返回」回到列表。

## 跑起来

```bash
cd SkeuoDemo
xcodegen generate
xcodebuild -project SkeuoDemo.xcodeproj -scheme SkeuoDemo \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' build
```

无签名构建加 `CODE_SIGNING_ALLOWED=NO`；CI 里就是这么跑的。

## CI

`.github/workflows/skeuo-ui.yml` 会依次以 `songs`、`nowplaying`、`albums`、`gallery` 启动四次，各截一张 1206×2622 的图，然后跑 `Tools/compare_shot.py` 把导航栏、标签栏与设计图并排，产物在 artifact 与 `Docs/CI/`。

## 还没做的

- 音频播放（示例工程只做 UI 状态机，不引 AVFoundation）。
- 与 Primuse 主工程的数据接线：`SkeuoPlayerRoot` 目前吃 `DemoPlayer`，迁移时把数据源换成 `NowPlayingController` + 资料库查询即可，组件层不用动。
