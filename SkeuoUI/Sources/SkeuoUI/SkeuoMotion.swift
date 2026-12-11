import SwiftUI

/// iOS 5 时代的动效节奏：短、直接、没有回弹。
/// 所有组件只从这里取时长，避免每个页面各写一套。
public enum SkeuoMotion {
    /// 按钮按下 / 松开
    public static let press = Animation.easeOut(duration: 0.12)
    /// 标签栏选中、分段控件换段
    public static let selection = Animation.easeOut(duration: 0.18)
    /// 列表高亮、进度条拖动
    public static let feedback = Animation.linear(duration: 0.10)
    /// 迷你播放条、面板出现
    public static let panel = Animation.easeOut(duration: 0.22)
    /// 整页切换 / 全屏播放页
    public static let screen = Animation.easeInOut(duration: 0.25)
}
