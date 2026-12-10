import SwiftUI
import UIKit

// MARK: - 尺寸

/// 尺寸以 iOS 5 官方手册为基线，按 iPhone 16 Pro 的 402×874pt 画布做现代化换算。
/// 全部集中在一处，页面与组件都只引用这里，改一个数就是全站同步。
public enum SkeuoMetrics {
    // MARK: 画布（iPhone 16 Pro）
    /// 逻辑画布 402×874pt，@3x 导出 1206×2622px。
    public static let screenSize = CGSize(width: 402, height: 874)
    /// 顶部安全区：状态栏 + 灵动岛，实测 59pt 量级。
    public static let safeAreaTop: CGFloat = 59
    /// 底部安全区：Home 指示条，34pt。
    public static let safeAreaBottom: CGFloat = 34
    /// 屏幕圆角 55pt，边缘内容需跟着裁切。
    public static let screenCornerRadius: CGFloat = 55
    /// 灵动岛 126×37pt，居中、距顶 11pt。
    public static let dynamicIslandSize = CGSize(width: 126, height: 37)

    // MARK: iOS 5 基线 + 现代修正
    public static let navBarHeight: CGFloat = 44
    /// iOS 5 官方 49，不改；底部安全区 34 另加。
    public static let tabBarHeight: CGFloat = 49
    /// iOS 5 官方 44，不改。
    public static let rowHeight: CGFloat = 44
    public static let darkRowHeight: CGFloat = 44
    public static let sectionHeaderHeight: CGFloat = 22
    public static let searchStripHeight: CGFloat = 44
    public static let controlBandHeight: CGFloat = 46
    public static let volumeAreaHeight: CGFloat = 44
    /// 迷你播放条：iOS 5 原为 44，本设计放到 56，与 49 标签栏、34 安全区成比例。
    public static let miniBarHeight: CGFloat = 56
    public static let morePanelHeight: CGFloat = 104
    public static let embedInset: CGFloat = 9
    public static let cornerRadius: CGFloat = 10
    public static let hairline: CGFloat = 1
    /// 滑块：槽 9、圆钮 iOS 5 是 23，现代抓握放到 26，命中区仍按 44 铺。
    public static let sliderTrackHeight: CGFloat = 9
    public static let sliderKnobSize: CGFloat = 26
    public static let sliderHitArea: CGFloat = 44
    /// 播放页封面：通宽正方形，官方手册里就是这样铺满导航栏与控制带之间。
    public static func artworkSide(for width: CGFloat) -> CGFloat { width }
}

// MARK: - 颜色

/// 取色自《iPhone 使用手册（iOS 5.0）》的正在播放 / 曲目列表 / 其他音频控制三页截图，
/// 再按全面屏的对比度做了微调（老屏幕偏灰，新屏偏亮，直接抄会显脏）。
public enum SkeuoColor {
    // 亮面导航栏：设计图实测剖面（@3x，x=250）
    // 14% #D9E6F3 → 26% #B3CBE4 → 45% #333442 → 50% #121320 → 80% #0A0B10。
    public static let navBarTop = Color(red: 0.788, green: 0.788, blue: 0.808)
    public static let navBarUpper = Color(red: 0.851, green: 0.902, blue: 0.953)
    public static let navBarGloss = Color(red: 0.702, green: 0.796, blue: 0.894)
    public static let navBarMid = Color(red: 0.220, green: 0.251, blue: 0.310)
    public static let navBarLower = Color(red: 0.051, green: 0.063, blue: 0.098)
    public static let navBarBase = Color(red: 0.027, green: 0.031, blue: 0.055)

    /// 标签栏底色与选中态（设计图 02 实测）
    public static let tabBarTop = Color(red: 0.184, green: 0.184, blue: 0.192)
    public static let tabBarBottom = Color(red: 0.063, green: 0.063, blue: 0.075)
    public static let tabSelectedTop = Color(red: 0.549, green: 0.808, blue: 0.992)
    public static let tabSelectedMid = Color(red: 0.039, green: 0.388, blue: 0.788)
    public static let tabSelectedBottom = Color(red: 0.106, green: 0.424, blue: 0.753)

    /// 导航栏下方那条浅灰蓝拉丝金属底（搜索栏所在的那一条）
    public static let chromeTop = Color(red: 0.82, green: 0.85, blue: 0.89)
    public static let chromeBottom = Color(red: 0.66, green: 0.70, blue: 0.75)

    /// 列表
    public static let listBackground = Color.white
    public static let separator = Color(red: 0.871, green: 0.871, blue: 0.871)
    public static let sectionHeaderTop = Color(red: 0.80, green: 0.82, blue: 0.85)
    public static let sectionHeaderBottom = Color(red: 0.64, green: 0.66, blue: 0.70)
    public static let darkRowTop = Color(white: 0.44)
    public static let darkRowBottom = Color(white: 0.34)
    public static let darkSeparator = Color(white: 0.16)

    /// 文字
    public static let text = Color.black
    public static let textSecondary = Color(white: 0.45)
    public static let textOnDark = Color.white
    public static let textOnDarkSecondary = Color(white: 0.68)
    public static let textOnAccent = Color.white

    /// iOS 蓝。界面里所有「可点的蓝字 / 蓝色三角 / 蓝色已填充」都用它。
    public static let accent = Color(red: 0.0, green: 0.478, blue: 1.0)
    public static let accentDark = Color(red: 0.0, green: 0.32, blue: 0.78)

    /// 按下高亮：整行铺蓝
    public static let rowHighlight = Color(red: 0.180, green: 0.565, blue: 1.0)

    /// 播放页与控制面板的底色
    public static let nowPlayingBase = Color(white: 0.10)
    public static let panelTop = Color(white: 0.28)
    public static let panelBottom = Color(white: 0.16)
    public static let trackGrooveTop = Color(white: 0.20)
    public static let trackGrooveBottom = Color(white: 0.30)
    public static let knobTop = Color.white
    public static let knobBottom = Color(white: 0.80)

    /// 让外部主题（例如 Primuse 的封面色）能替换强调色，其余颜色保持拟物不变。
    public static func accent(_ color: Color) -> Color { color }
}

// MARK: - 字体

/// iOS 5 用的是 Helvetica。系统里 Helvetica Neue 一直都在，拿不到就退回系统字体。
public enum SkeuoFont {
    private static func helvetica(_ size: CGFloat, _ weight: Font.Weight) -> Font {
        if UIFont(name: "HelveticaNeue", size: size) != nil {
            switch weight {
            case .bold: return .custom("HelveticaNeue-Bold", size: size)
            case .medium: return .custom("HelveticaNeue-Medium", size: size)
            default: return .custom("HelveticaNeue", size: size)
            }
        }
        return .system(size: size, weight: weight)
    }

    /// 导航栏标题：17pt 粗体
    public static func navTitle() -> Font { helvetica(17, .bold) }
    /// 导航栏上下两行（艺人 / 专辑）：11pt
    public static func navSubtitle() -> Font { helvetica(11, .medium) }
    /// 列表行主标题：16pt 粗体
    public static func rowTitle() -> Font { helvetica(16, .bold) }
    /// 列表行细节（时长、首数）：13pt
    public static func rowDetail() -> Font { helvetica(13, .medium) }
    /// 分组标题：13pt 粗体
    public static func sectionHeader() -> Font { helvetica(13, .bold) }
    /// 面板小字（1 of 12）
    public static func panelCaption() -> Font { helvetica(11, .medium) }
    /// 时间码
    public static func timecode() -> Font { helvetica(11, .bold) }
    /// 标签栏文字：10pt
    public static func tabLabel() -> Font { helvetica(10, .medium) }
}

// MARK: - 表面

/// 所有渐变都收在这里，组件只管拼装。
public enum SkeuoSurface {
    public static let navBar = LinearGradient(
        stops: [
            .init(color: SkeuoColor.navBarTop, location: 0.0),
            .init(color: SkeuoColor.navBarUpper, location: 0.13),
            .init(color: SkeuoColor.navBarGloss, location: 0.26),
            .init(color: SkeuoColor.navBarMid, location: 0.45),
            .init(color: SkeuoColor.navBarLower, location: 0.52),
            .init(color: SkeuoColor.navBarBase, location: 1.0)
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let tabBar = LinearGradient(
        colors: [SkeuoColor.tabBarTop, SkeuoColor.tabBarBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    /// 标签栏选中格：顶部 sky、腰线深蓝、底部回亮一点，模拟玻璃
    public static let tabSelected = LinearGradient(
        stops: [
            .init(color: SkeuoColor.tabSelectedTop, location: 0.0),
            .init(color: SkeuoColor.tabSelectedMid, location: 0.55),
            .init(color: SkeuoColor.tabSelectedBottom, location: 1.0)
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let chrome = LinearGradient(
        colors: [SkeuoColor.chromeTop, SkeuoColor.chromeBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let sectionHeader = LinearGradient(
        colors: [SkeuoColor.sectionHeaderTop, SkeuoColor.sectionHeaderBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let darkRow = LinearGradient(
        colors: [SkeuoColor.darkRowTop, SkeuoColor.darkRowBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let panel = LinearGradient(
        colors: [SkeuoColor.panelTop, SkeuoColor.panelBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let groove = LinearGradient(
        colors: [SkeuoColor.trackGrooveTop, SkeuoColor.trackGrooveBottom],
        startPoint: .top,
        endPoint: .bottom
    )

    public static func accentFill(_ accent: Color) -> LinearGradient {
        LinearGradient(
            colors: [accent.opacity(0.95), accent.opacity(0.75)],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    /// 亮面按钮的白色高光：上半段一层从 45% 到透明的白。
    public static let gloss = LinearGradient(
        stops: [
            .init(color: .white.opacity(0.45), location: 0.0),
            .init(color: .white.opacity(0.06), location: 0.5),
            .init(color: .clear, location: 0.52)
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let knob = LinearGradient(
        colors: [SkeuoColor.knobTop, SkeuoColor.knobBottom],
        startPoint: .top,
        endPoint: .bottom
    )
}
