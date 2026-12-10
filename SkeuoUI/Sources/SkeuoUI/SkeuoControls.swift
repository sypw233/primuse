import SwiftUI

// MARK: - 按钮

/// 拟物按钮的几种皮：导航栏上的亮面小键、蓝色主按钮、深色控制键、纯图标键。
public enum SkeuoButtonStyleKind {
    case glass      // 导航栏右侧的亮面小键（黑灰底 + 白字）
    case blue       // 主行动：蓝渐变、白字
    case dark       // 深色面板上的控制键
    case icon       // 只有图标的透明键
}

public struct SkeuoButton: View {
    public var title: String?
    public var systemImage: String?
    public var kind: SkeuoButtonStyleKind
    public var isEnabled: Bool
    public var action: () -> Void

    @State private var isPressed = false

    public init(
        _ title: String? = nil,
        systemImage: String? = nil,
        kind: SkeuoButtonStyleKind = .glass,
        isEnabled: Bool = true,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.kind = kind
        self.isEnabled = isEnabled
        self.action = action
    }

    public var body: some View {
        content
            .opacity(isEnabled ? 1 : 0.45)
            .scaleEffect(isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: isPressed)
            .onTapGesture {
                guard isEnabled else { return }
                action()
            }
            .simultaneousGesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in if isEnabled { isPressed = true } }
                    .onEnded { _ in isPressed = false }
            )
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(isEnabled ? .isButton : [])
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .glass:
            label(foreground: SkeuoColor.textOnDark)
                .padding(.horizontal, 9)
                .frame(height: 29)
                .background(
                    LinearGradient(
                        colors: [Color(white: 0.46), Color(white: 0.24), Color(white: 0.20)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .skeuoBevel(cornerRadius: 5, light: 0.7, dark: 0.6)
                .skeuoGloss(cornerRadius: 5)
                .shadow(color: .black.opacity(0.35), radius: 1, y: 1)

        case .blue:
            label(foreground: SkeuoColor.textOnAccent)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.35, green: 0.68, blue: 1.0), SkeuoColor.accent, SkeuoColor.accentDark],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .skeuoBevel(cornerRadius: 8, light: 0.75, dark: 0.45)
                .skeuoGloss(cornerRadius: 8)
                .shadow(color: .black.opacity(0.3), radius: 2, y: 1)

        case .dark:
            label(foreground: SkeuoColor.textOnDark)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(SkeuoSurface.panel)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .skeuoBevel(cornerRadius: 6, light: 0.4, dark: 0.6)

        case .icon:
            label(foreground: SkeuoColor.textOnDark)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
    }

    @ViewBuilder
    private func label(foreground: Color) -> some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .semibold))
            }
            if let title {
                Text(title)
                    .font(SkeuoFont.rowDetail())
                    .lineLimit(1)
            }
        }
        .foregroundStyle(foreground)
    }
}

// MARK: - 搜索框

/// 内嵌圆角搜索框：白底、左侧放大镜、右侧清除键。
public struct SkeuoSearchField: View {
    @Binding public var text: String
    public var placeholder: String

    public init(text: Binding<String>, placeholder: String = "搜索") {
        self._text = text
        self.placeholder = placeholder
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color(white: 0.55))
            TextField(placeholder, text: $text)
                .font(SkeuoFont.rowTitle())
                .foregroundStyle(SkeuoColor.text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Color(white: 0.62))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 30)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        .skeuoInset(cornerRadius: 15)
    }
}

/// 搜索框所在的那条浅灰蓝金属底，直接当列表的页头用。
public struct SkeuoSearchStrip<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .padding(.horizontal, 8)
            .frame(height: SkeuoMetrics.searchStripHeight)
            .frame(maxWidth: .infinity)
            .background(SkeuoSurface.chrome)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.black.opacity(0.35))
                    .frame(height: SkeuoMetrics.hairline)
            }
    }
}

// MARK: - 星级

/// 五颗实心星：点在不足一星的位置按整星算，再点同一颗取消到 0。
public struct SkeuoStarRating: View {
    @Binding public var rating: Int
    public var starSize: CGFloat
    public var showsShadows: Bool

    public init(rating: Binding<Int>, starSize: CGFloat = 22, showsShadows: Bool = true) {
        self._rating = rating
        self.starSize = starSize
        self.showsShadows = showsShadows
    }

    public var body: some View {
        HStack(spacing: 10) {
            ForEach(1...5, id: \.self) { index in
                Button {
                    rating = (rating == index) ? 0 : index
                } label: {
                    Image(systemName: "star.fill")
                        .font(.system(size: starSize, weight: .regular))
                        .foregroundStyle(index <= rating ? Color.white : Color(white: 0.42))
                        .shadow(color: .black.opacity(showsShadows ? 0.55 : 0), radius: 1, y: 1)
                        .frame(width: starSize + 6, height: starSize + 6)
                }
                .buttonStyle(.plain)
            }
        }
        .animation(.easeOut(duration: 0.12), value: rating)
    }
}

// MARK: - 分段控件

/// 两段式拟物分段控件（列表 / 网格、专辑 / 艺人这类切换）。
public struct SkeuoSegmentedControl: View {
    @Binding public var selection: Int
    public var titles: [String]

    public init(selection: Binding<Int>, titles: [String]) {
        self._selection = selection
        self.titles = titles
    }

    public var body: some View {
        HStack(spacing: 1) {
            ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                let selected = index == selection
                Text(title)
                    .font(SkeuoFont.rowDetail())
                    .foregroundStyle(selected ? SkeuoColor.textOnAccent : SkeuoColor.text)
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background {
                        if selected {
                            LinearGradient(
                                colors: [Color(red: 0.30, green: 0.60, blue: 1.0), SkeuoColor.accent, SkeuoColor.accentDark],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        } else {
                            LinearGradient(
                                colors: [Color(white: 0.99), Color(white: 0.84)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        }
                    }
                    .contentShape(Rectangle())
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.15)) { selection = index }
                    }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .skeuoBevel(cornerRadius: 6, light: 0.8, dark: 0.45)
        .skeuoGloss(cornerRadius: 6)
        .padding(.horizontal, 8)
    }
}

// MARK: - 开关

/// 拟物开关：凹槽 + 圆钮，开是蓝色。
public struct SkeuoSwitch: View {
    @Binding public var isOn: Bool

    public init(isOn: Binding<Bool>) {
        self._isOn = isOn
    }

    public var body: some View {
        Capsule(style: .continuous)
            .fill(isOn ? SkeuoSurface.accentFill(SkeuoColor.accent) : LinearGradient(
                colors: [Color(white: 0.86), Color(white: 0.97)],
                startPoint: .top,
                endPoint: .bottom
            ))
            .frame(width: 79, height: 27)
            .overlay(alignment: .top) {
                Capsule(style: .continuous)
                    .fill(LinearGradient(colors: [.black.opacity(0.22), .clear], startPoint: .top, endPoint: .bottom))
                    .frame(height: 14)
            }
            .overlay(alignment: isOn ? .trailing : .leading) {
                Circle()
                    .fill(SkeuoSurface.knob)
                    .frame(width: 25, height: 25)
                    .shadow(color: .black.opacity(0.35), radius: 1.5, y: 1)
                    .padding(2)
            }
            .skeuoBevel(cornerRadius: 14, light: 0.5, dark: 0.4)
            .contentShape(Capsule())
            .onTapGesture {
                withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) { isOn.toggle() }
            }
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(isOn ? "开" : "关")
    }
}


// MARK: - 步进器

/// iOS 5 的 UIStepper：左右两块玻璃键，中间一条发丝分隔线，整体 94×29。
public struct SkeuoStepper: View {
    @Binding public var value: Int
    public var range: ClosedRange<Int>
    public var step: Int

    public init(value: Binding<Int>, in range: ClosedRange<Int> = 0...999, step: Int = 1) {
        self._value = value
        self.range = range
        self.step = step
    }

    public var body: some View {
        HStack(spacing: 0) {
            key("minus", enabled: value > range.lowerBound) { value = max(range.lowerBound, value - step) }
            Rectangle()
                .fill(Color.black.opacity(0.28))
                .frame(width: SkeuoMetrics.hairline)
            key("plus", enabled: value < range.upperBound) { value = min(range.upperBound, value + step) }
        }
        .frame(width: 94, height: 29)
        .background(
            LinearGradient(
                colors: [Color(white: 0.97), Color(white: 0.80)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(Color.black.opacity(0.25), lineWidth: SkeuoMetrics.hairline)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("数值")
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: value = min(range.upperBound, value + step)
            case .decrement: value = max(range.lowerBound, value - step)
            @unknown default: break
            }
        }
    }

    private func key(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(enabled ? Color(white: 0.15) : Color(white: 0.55))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}
