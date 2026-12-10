# 用 GitHub Actions 跑 UI 验收

SwiftUI 在 Linux 上编译不了，所以验收放进 Actions 的 macOS 机器：把 `SkeuoGalleryView` 装进一个只依赖 `SkeuoUI` 的极简 App（`SkeuoDemo/`），在 **iPhone 16 Pro 模拟器**里跑起来截图，再和 `Docs/Design/Components/` 的设计图裁成并排对照。

## 为什么不构建 Primuse 主工程

主工程要拉 GRDB、SwiftNIO、libnfs、SFBAudioEngine 一堆依赖，只为一个标签栏截图不值。`SkeuoDemo/project.yml` 是独立的 xcodegen 工程，`packages` 里只有本地 `../SkeuoUI`，构建时间从十几分钟压到一两分钟，也不会因为主工程某个平台编译失败而挡住组件验收。

## 流水线做了什么

`.github/workflows/skeuo-ui.yml`：

1. `xcodegen generate`（在 `SkeuoDemo/` 里）
2. 找一台可用的 iPhone 模拟器，优先 `iPhone 16 Pro`，退到 `iPhone 16`、`iPhone 15 Pro`
3. `xcodebuild build`，`CODE_SIGNING_ALLOWED=NO`
4. `simctl` 启动模拟器，状态栏固定成 9:41 / 满电 / 满格（和设计图一致），安装并启动
5. `simctl io screenshot` 截 1206×2622 的整屏
6. `Tools/compare_shot.py` 自动找导航栏、按安全区裁标签栏，和设计图并排拼成 `compare-nav.png`、`compare-tab.png`，并算一个平均绝对色差 `metrics.json`
7. 上传 `out/` 作为 artifact

## 本地等价命令

```bash
cd SkeuoDemo
xcodegen generate
xcodebuild build -project SkeuoDemo.xcodeproj -scheme SkeuoDemo \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro' \
  -derivedDataPath build CODE_SIGNING_ALLOWED=NO
xcrun simctl boot 'iPhone 16 Pro' && open -a Simulator
xcrun simctl install booted build/Build/Products/Debug-iphonesimulator/SkeuoDemo.app
xcrun simctl launch booted com.welape.SkeuoDemo
xcrun simctl io booted screenshot gallery.png
python3 ../Tools/compare_shot.py gallery.png ../Docs/Design/Components out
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

runner 用的是 `macos-26`（这个账号此前成功出过 iOS 截图的那台）。2026-12-10 下午连续三次触发都停在 queued，15 分钟后被 GitHub 取消（`macos-15` 同样，`macos-14` 直接不可用）——是 macOS 池排队，不是工作流本身报错：job 的 `steps` 为空、`runner_name` 为空。等池子空闲时重跑即可，代码与产物路径都已经固定。
