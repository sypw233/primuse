# CI 实拍记录

第一次真正跑通的运行：[48581677193](https://github.com/sypw233/primuse/actions/runs/48581677193)，runner 是 `macos-15`，2 分半完成：xcodegen → xcodebuild → iPhone 16 Pro 模拟器 → 截图 → 对照 → 上传。产物就是本目录这几张。

## 截图暴露的问题（已修）

照片比任何 token 对账都直接。第一张 `gallery.png` 一出来就看见四处硬伤：

1. **整页溢出 44 pt**。`SkeuoGalleryView` 里既写了 `.padding(.top, 44)`，又写了 `.ignoresSafeArea(edges: .bottom)`，VStack 比屏幕高了 44 pt，于是整体上下居中溢出：顶部多出一条 62 pt 黑带，底部标签栏被切掉 35 pt，文字只剩半截。对照图 `compare-tab.png` 右侧能直接看到「歌曲」被压到屏幕外。
2. **返回键是空的**。展厅调用 `SkeuoBackButton()` 没给 action，组件按设计返回 `Color.clear`，所以左边什么都没有。
3. **标签图标不对**。`mic` 和 `rectangle.stack` 在真机上分别渲染成麦克风和方框，和设计图的「人形」「唱片」都不像。
4. **搜索框成了胶囊**。`RoundedRectangle(cornerRadius: 15)` 配 30 pt 高，正好是半个圆；iOS 5 的 UISearchBar 是 10 pt 圆角的方框。

对应改动在 `3e952db`：去掉那两行布局修饰、给返回键补空 action、艺人换 `person.fill`、专辑换 `opticaldisc`、搜索框圆角收到 9。同时把 `compare_shot.py` 的导航栏定位从「找第一段暗行」改成固定 59 pt 安全区下沿——原来全屏黑底时它会把状态栏黑带当成导航栏，`nav_mae 94.4` 就是这么来的假数。

## 还没拿到的

修复后的确认截图还没出：15:40、15:51、16:06 三次重跑都卡在 macOS 池排队，15 分钟后被 GitHub 取消（job 的 steps 为空）。池子下午只放出来过两次机器（15:32 那次跑成了），其余时间都在排队。工作流本身没问题，等有空位重跑即可。

## 文件

| 文件 | 说明 |
| --- | --- |
| `gallery.png` | 修复前的整屏实拍，1206×2622 |
| `compare-nav.png` | 左设计图、右实拍导航栏（定位算法有误，仅作留档） |
| `compare-tab.png` | 左设计图、右实拍标签栏，能直接看到被切掉的下沿 |
| `shot-nav.png` / `shot-tab.png` | 裁出来的原始切片 |
| `metrics.json` | 首轮的色差数，导航栏那项因定位错误不可用 |
