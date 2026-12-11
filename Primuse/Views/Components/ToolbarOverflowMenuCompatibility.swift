import SwiftUI

#if compiler(<6.3)
/// Xcode 26 SDK 没有 iOS 27 才有的 `ToolbarOverflowMenu`。上游代码在
/// `#available(iOS 27.0, *)` 分支里引用了它，旧 SDK 仍要做类型检查。
/// 这里提供同名的保守实现：旧系统上永远不会走到该分支，仅用于让工程可编译。
struct ToolbarOverflowMenu<Content: View>: ToolbarContent {
    @ViewBuilder var content: () -> Content

    @ToolbarContentBuilder
    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                content()
            } label: {
                Image(systemName: "ellipsis")
            }
            .accessibilityLabel(Text("a11y_more_actions"))
        }
    }
}
#endif
