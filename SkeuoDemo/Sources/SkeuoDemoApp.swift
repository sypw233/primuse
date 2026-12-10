import SwiftUI
import SkeuoUI

/// 只做一件事：把 SkeuoGalleryView 装进一个真 App，交给 GitHub Actions 在
/// iPhone 16 Pro 模拟器上跑起来截图，用来跟 Docs/Design 下的设计图对账。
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
