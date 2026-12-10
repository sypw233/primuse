import SwiftUI
import SkeuoUI

/// 两个入口：默认是可交互播放器 `SkeuoPlayerRoot`；`SKEUO_SCREEN=gallery`
/// 时切到组件展厅。CI 会在 iPhone 16 Pro 模拟器上分别用 songs / nowplaying /
/// albums / gallery 启动四次并截图，跟 Docs/Design 下的设计图对账。
@main
struct SkeuoDemoApp: App {
    var body: some Scene {
        WindowGroup {
            Group {
                if ProcessInfo.processInfo.environment["SKEUO_SCREEN"] == "gallery" {
                    SkeuoGalleryView()
                        .preferredColorScheme(.light)
                } else {
                    SkeuoPlayerRoot()
                }
            }
            .statusBarHidden(false)
        }
    }
}
