import SwiftUI

// MARK: - 斜面

/// 拟物界面的立体感其实只有两笔：外圈一条「上亮下暗」的细描边，
/// 内圈一条反过来的暗边。这里做成一个修饰器，任何形状都能套。
public struct SkeuoBevel: ViewModifier {
    public var cornerRadius: CGFloat
    public var lightOpacity: Double
    public var darkOpacity: Double
    public var lineWidth: CGFloat

    public init(
        cornerRadius: CGFloat = SkeuoMetrics.cornerRadius,
        lightOpacity: Double = 0.55,
        darkOpacity: Double = 0.35,
        lineWidth: CGFloat = 1
    ) {
        self.cornerRadius = cornerRadius
        self.lightOpacity = lightOpacity
        self.darkOpacity = darkOpacity
        self.lineWidth = lineWidth
    }

    public func body(content: Content) -> some View {
        content
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.white.opacity(lightOpacity), .black.opacity(darkOpacity)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: lineWidth
                    )
            }
    }
}

public extension View {
    /// 一圈上亮下暗的细描边。
    func skeuoBevel(
        cornerRadius: CGFloat = SkeuoMetrics.cornerRadius,
        light: Double = 0.55,
        dark: Double = 0.35
    ) -> some View {
        modifier(SkeuoBevel(cornerRadius: cornerRadius, lightOpacity: light, darkOpacity: dark))
    }

    /// 亮面：上半段一层白色高光，切在 52% 处——这是 iOS 5 玻璃按钮的标志。
    func skeuoGloss(cornerRadius: CGFloat = SkeuoMetrics.cornerRadius) -> some View {
        overlay {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(SkeuoSurface.gloss)
                .allowsHitTesting(false)
        }
    }

    /// 一条 1px 的亮分割线，贴在某条边的内侧。
    func skeuoHairline(_ edge: Edge, color: Color = .white.opacity(0.25)) -> some View {
        overlay(alignment: edge.alignment) {
            Rectangle()
                .fill(color)
                .frame(
                    width: edge.isHorizontal ? nil : SkeuoMetrics.hairline,
                    height: edge.isHorizontal ? SkeuoMetrics.hairline : nil
                )
        }
    }
}

private extension Edge {
    var isHorizontal: Bool { self == .top || self == .bottom }
    var alignment: Alignment {
        switch self {
        case .top: return .top
        case .bottom: return .bottom
        case .leading: return .leading
        case .trailing: return .trailing
        }
    }
}

// MARK: - 内凹

/// 内凹轨道（搜索框、进度条槽、音量槽）：外圈暗边 + 顶部一道内阴影。
public struct SkeuoInset: ViewModifier {
    public var cornerRadius: CGFloat

    public init(cornerRadius: CGFloat = 8) {
        self.cornerRadius = cornerRadius
    }

    public func body(content: Content) -> some View {
        content
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [.black.opacity(0.38), .white.opacity(0.55)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            }
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [.black.opacity(0.18), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: cornerRadius)
                    .blendMode(.multiply)
                    .allowsHitTesting(false)
            }
    }
}

public extension View {
    /// 做成「按进去」的槽。
    func skeuoInset(cornerRadius: CGFloat = 8) -> some View {
        modifier(SkeuoInset(cornerRadius: cornerRadius))
    }
}
