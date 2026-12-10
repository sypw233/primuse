import SwiftUI

// MARK: - 列表容器

/// 分组列表的容器：白底、贴边、行与行之间一条 1px 灰线。
/// 用法与系统 List 接近，但完全自绘——没有系统 List 的圆角卡片、没有额外内边距。
///
/// ```swift
/// SkeuoList {
///     SkeuoListSection("A") {
///         SkeuoListRow(title: "Aurora Field", detail: "5 首", showsChevron: true) { … }
///     }
/// }
/// ```
public struct SkeuoList<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 0) {
            content
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(SkeuoColor.listBackground)
    }
}

/// 一组行 + 可选的分组标题（浅灰渐变条）。
public struct SkeuoListSection<Content: View>: View {
    private let title: String?
    private let content: Content

    public init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 0) {
            if let title {
                Text(title)
                    .font(SkeuoFont.sectionHeader())
                    .foregroundStyle(SkeuoColor.text)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: SkeuoMetrics.sectionHeaderHeight)
                    .background(SkeuoSurface.sectionHeader)
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(Color.black.opacity(0.25))
                            .frame(height: SkeuoMetrics.hairline)
                    }
            }
            content
        }
    }
}

// MARK: - 行

/// 列表行。三种形态都在这里：普通白底、正在播（蓝色小喇叭 + 蓝字）、深色行（粗白字）。
public struct SkeuoListRow: View {
    public var title: String
    public var detail: String?
    public var subtitle: String?
    public var isPlaying: Bool
    public var isDark: Bool
    public var showsChevron: Bool
    public var showsSeparator: Bool
    public var leading: AnyView?
    public var action: (() -> Void)?

    public init(
        title: String,
        detail: String? = nil,
        subtitle: String? = nil,
        isPlaying: Bool = false,
        isDark: Bool = false,
        showsChevron: Bool = false,
        showsSeparator: Bool = true,
        action: (() -> Void)? = nil
    ) {
        self.title = title
        self.detail = detail
        self.subtitle = subtitle
        self.isPlaying = isPlaying
        self.isDark = isDark
        self.showsChevron = showsChevron
        self.showsSeparator = showsSeparator
        self.leading = nil
        self.action = action
    }

    /// 带自定义前导视图（序号、星级、勾选）的行。
    public init<Leading: View>(
        title: String,
        detail: String? = nil,
        subtitle: String? = nil,
        isPlaying: Bool = false,
        isDark: Bool = false,
        showsChevron: Bool = false,
        showsSeparator: Bool = true,
        @ViewBuilder leading: () -> Leading,
        action: (() -> Void)? = nil
    ) {
        self.init(
            title: title,
            detail: detail,
            subtitle: subtitle,
            isPlaying: isPlaying,
            isDark: isDark,
            showsChevron: showsChevron,
            showsSeparator: showsSeparator,
            action: action
        )
        self.leading = AnyView(leading())
    }

    @State private var isPressed = false

    public var body: some View {
        rowContent
            .onTapGesture {
                action?()
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard action != nil, !isPressed else { return }
                        withAnimation(.linear(duration: 0.05)) { isPressed = true }
                    }
                    .onEnded { _ in
                        withAnimation(.linear(duration: 0.12)) { isPressed = false }
                    }
            )
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(action == nil ? [] : .isButton)
    }

    private var rowContent: some View {
        HStack(spacing: 8) {
            if let leading {
                leading
            }
            if isPlaying {
                Image(systemName: "speaker.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(isPressed ? SkeuoColor.textOnAccent : SkeuoColor.accent)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(SkeuoFont.rowTitle())
                    .foregroundStyle(titleColor)
                    .lineLimit(1)
                if let subtitle {
                    Text(subtitle)
                        .font(SkeuoFont.rowDetail())
                        .foregroundStyle(detailColor)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            if let detail {
                Text(detail)
                    .font(SkeuoFont.rowDetail())
                    .foregroundStyle(detailColor)
                    .monospacedDigit()
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(isPressed ? SkeuoColor.textOnAccent.opacity(0.8) : Color(white: 0.62))
            }
        }
        .padding(.horizontal, 12)
        .frame(height: isDark ? SkeuoMetrics.darkRowHeight : SkeuoMetrics.rowHeight)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(rowBackground)
        .overlay(alignment: .top) {
            if isPressed {
                Rectangle()
                    .fill(Color.white.opacity(0.20))
                    .frame(height: 1)
            }
        }
        .overlay(alignment: .bottom) {
            if showsSeparator, !isPressed {
                Rectangle()
                    .fill(isDark ? SkeuoColor.darkSeparator : SkeuoColor.separator)
                    .frame(height: SkeuoMetrics.hairline)
                    .padding(.leading, leading == nil ? 0 : 12)
            }
        }
        .contentShape(Rectangle())
    }

    private var titleColor: Color {
        if isPressed { return SkeuoColor.textOnAccent }
        if isDark { return SkeuoColor.textOnDark }
        if isPlaying { return SkeuoColor.accent }
        return SkeuoColor.text
    }

    private var detailColor: Color {
        if isPressed { return SkeuoColor.textOnAccent.opacity(0.85) }
        return isDark ? SkeuoColor.textOnDarkSecondary : SkeuoColor.textSecondary
    }

    @ViewBuilder
    private var rowBackground: some View {
        if isPressed {
            LinearGradient(
                colors: [SkeuoColor.rowHighlight, SkeuoColor.accentDark],
                startPoint: .top,
                endPoint: .bottom
            )
        } else if isDark {
            SkeuoSurface.darkRow
        } else {
            SkeuoColor.listBackground
        }
    }
}

/// 行按钮的按压反馈（供自定义行内容复用）：手指按下立刻整行变蓝——iOS 5 就是这样，不等点击结束。
public struct SkeuoRowButtonStyle: ButtonStyle {
    public var isDark: Bool

    public init(isDark: Bool = false) {
        self.isDark = isDark
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .overlay {
                if configuration.isPressed {
                    LinearGradient(
                        colors: [SkeuoColor.rowHighlight, SkeuoColor.accentDark],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .opacity(0.9)
                    .allowsHitTesting(false)
                }
            }
    }
}

// MARK: - 字母索引条

/// 右侧 A–Z 索引条。只在分组多于一组时显示，点字母跳到对应分组。
public struct SkeuoIndexRail: View {
    public var letters: [String]
    public var onSelect: (Int) -> Void

    public init(letters: [String], onSelect: @escaping (Int) -> Void) {
        self.letters = letters
        self.onSelect = onSelect
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(letters.enumerated()), id: \.offset) { index, letter in
                Text(letter)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(SkeuoColor.accent)
                    .frame(maxHeight: .infinity)
                    .contentShape(Rectangle())
                    .onTapGesture { onSelect(index) }
            }
        }
        .frame(width: 16)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.001))
    }
}
