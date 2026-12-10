# 用 GitHub Actions 跑 UI 验收

SwiftUI 在 Linux 上编译不了，所以验收放进 Actions 的 macOS 机器：把 `SkeuoDemo` 装进模拟器，在 **iPhone 16 Pro** 里依次跑 `songs` / `nowplaying` / `albums` / `gallery` 四个屏幕并截图，再和 `Docs/Design/` 的设计图并排对照。

## 为什么不构建 Primuse 主工程

主工程要拉 GRDB、SwiftNIO、libnfs、SFBAudioEngine 一堆依赖，只为一个标签栏截图不值。`SkeuoDemo/project.yml` 是独立的 xcodegen 工程，`packages` 里只有本地 `../SkeuoUI`，构建时间从十几分钟压到一两分钟，也不会因为主工程某个平台编译失败而挡住组件验收。

## 流水线做了什么

`.github/workflows/skeuo-ui.yml`：

1. `xcodegen generate`（在 `SkeuoDemo/` 里）
2. 找一台可用的 iPhone 模拟器，优先 `iPhone 16 Pro`，退到 `iPhone 16`、`iPhone 15 Pro`
3. `xcodebuild build`，`CODE_SIGNING_ALLOWED=NO`
4. `simctl` 启动模拟器，状态栏固定成 9:41 / 满电 / 满格（和设计图一致），安装
5. 用 `SIMCTL_CHILD_SKEUO_SCREEN=<screen>` 启动四次，每次 `simctl io screenshot` 截 1206×2622 的整屏
6. `Tools/compare_shot.py` 裁导航栏/标签栏并与组件设计图并排，输出 `compare-nav.png`、`compare-tab.png`、`metrics.json`
7. `Tools/contact_sheet.py` 拼 2×2 联络表 `sheet.png`；`Tools/compare_screens.py` 生成 `compare-songs.png`、`compare-nowplaying.png`、`compare-albums.png`
8. 上传 `out/` 作为 artifact

## 本地等价命令

```bash
cd SkeuoDemo
xcodegen generate
xcodebuild build -project SkeuoDemo.xcodeproj -scheme SkeuoDemo \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO
xcrun simctl boot 'iPhone 16 Pro' && open -a Simulator
xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/SkeuoDemo.app
SIMCTL_CHILD_SKEUO_SCREEN=songs xcrun simctl launch --terminate-running booted com.welape.SkeuoDemo
xcrun simctl io booted screenshot songs.png
python3 ../Tools/compare_shot.py songs.png ../Docs/Design/Components out
python3 ../Tools/contact_sheet.py out out/sheet.png
```

## 怎么读结果

- `compare-*.png`：左边设计图、右边模拟器截图，等宽等高，直接看差在哪。
- `metrics.json` 的 `*_mae`：平均每通道色差，0–255。**它只适合发现「整条颜色跑偏」**（比如标签栏蓝成紫色），不适合判断字形与圆角；换机器、换模拟器版本都会让数抖 2–3，别拿它当像素级门槛。
- 截图是整屏，所以导航栏上方的状态栏、标签栏下方的 Home 指示条都会入镜；`compare_shot.py` 已按 59 / 34 pt 安全区把它们裁掉。

## 当前状态

工作流已经进仓库，触发方式：Actions → Skeuo UI Verify → Run workflow，或

```bash
gh workflow run skeuo-ui.yml --repo sypw233/primuse
```

runner 默认 `macos-15`，`workflow_dispatch` 可传 `runner` 覆盖。2026-12-10 下午连续多次触发都停在 queued（`macos-15` / `macos-26` 同样，`macos-14` 不可用），是 macOS 池排队，不是工作流报错：job 的 `steps` 为空、`runner_name` 为空。当天 17:20 与 15:0x 各抢到过一次，说明池子会间歇放量；等空闲时重跑即可。

## 已有产物

- `Docs/CI/gallery.png`：修复后的组件展厅实拍（1206×2622）。
- `Docs/CI/compare-nav.png` / `compare-tab.png`：导航栏、标签栏与设计图并排。
- `Docs/CI/metrics.json`：`nav_mae` / `tab_mae`，只用于发现整条色偏。
