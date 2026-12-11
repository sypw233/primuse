import SwiftUI

// MARK: - 导航栏

/// 44pt 亮面导航栏。标题支持一行，也支持「艺人 / 歌名 / 专辑」三行堆叠——播放页用的就是后者。
/// 内容区自己决定要不要延伸到状态栏：全面屏上把 `.ignoresSafeArea(edges: .top)` 加在外面即可。
public struct SkeuoNavigationBar<Leading: View, Trailing: View>: View {
    public var title: String?
    public var artist: String?
    public var album: String?
    private let leading: Leading
    private let trailing: Trailing

    public init(
        title: String? = nil,
        artist: String? = nil,
        album: String? = nil,
        @ViewBuilder leading: () -> Leading,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.leading = leading()
        self.trailing = trailing()
    }

    public var body: some View {
        ZStack {
            titleStack
                .padding(.horizontal, 56)

            HStack(spacing: 0) {
                leading
                Spacer(minLength: 8)
                trailing
            }
            .padding(.horizontal, 8)
        }
        .frame(height: SkeuoMetrics.navBarHeight)
        .frame(maxWidth: .infinity)
        .background(SkeuoSurface.navBar)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.white.opacity(0.28))
                .frame(height: SkeuoMetrics.hairline)
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.10))
                .frame(height: SkeuoMetrics.hairline)
        }
    }

    @ViewBuilder
    private var titleStack: some View {
        if let artist, let title {
            VStack(spacing: -1) {
                Text(artist)
                    .font(SkeuoFont.navSubtitle())
                    .foregroundStyle(SkeuoColor.textOnDarkSecondary)
                Text(title)
                    .font(SkeuoFont.navTitle())
                    .foregroundStyle(SkeuoColor.textOnDark)
                if let album {
                    Text(album)
                        .font(SkeuoFont.navSubtitle())
                        .foregroundStyle(SkeuoColor.textOnDarkSecondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.75)
            .shadow(color: .black.opacity(0.5), radius: 0, y: -1)
        } else if let title {
            Text(title)
                .font(SkeuoFont.navTitle())
                .foregroundStyle(SkeuoColor.textOnDark)
                .lineLimit(1)
                .shadow(color: .black.opacity(0.5), radius: 0, y: -1)
        }
    }
}

public extension SkeuoNavigationBar where Leading == SkeuoBackButton, Trailing == EmptyView {
    /// 只要标题 + 返回键的常见组合。
    init(title: String?, onBack: (() -> Void)? = nil) {
        self.init(title: title) {
            SkeuoBackButton(action: onBack ?? {})
        } trailing: {
            EmptyView()
        }
    }
}

/// 左上角那块亮面箭头。没有 action 时自动隐藏（根页面）。
public struct SkeuoBackButton: View {
    public var title: String?
    public var action: (() -> Void)?

    public init(_ title: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        if let action {
            SkeuoButton(title, systemImage: "chevron.left", kind: .glass) { action() }
                .frame(minWidth: title == nil ? 42 : 74)
        } else {
            Color.clear.frame(width: title == nil ? 42 : 74, height: 29)
        }
    }
}

// MARK: - 标签栏

public struct SkeuoTabItem {
    public var title: String
    public var systemImage: String

    public init(title: String, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }
}

/// 49pt 五格标签栏。选中项是一块从黑到蓝的玻璃高亮，图标与文字变白。
public struct SkeuoTabBar: View {
    @Binding public var selection: Int
    public var items: [SkeuoTabItem]
    public var onReselect: ((Int) -> Void)?

    public init(selection: Binding<Int>, items: [SkeuoTabItem], onReselect: ((Int) -> Void)? = nil) {
        self._selection = selection
        self.items = items
        self.onReselect = onReselect
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                tab(item: item, index: index)
            }
        }
        .frame(height: SkeuoMetrics.tabBarHeight)
        .frame(maxWidth: .infinity)
        .background(SkeuoSurface.tabBar)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.22))
                .frame(height: SkeuoMetrics.hairline)
        }
        .animation(SkeuoMotion.selection, value: selection)
    }

    private func tab(item: SkeuoTabItem, index: Int) -> some View {
        let selected = index == selection
        return VStack(spacing: 1) {
            Image(systemName: item.systemImage)
                .font(.system(size: 21, weight: .regular))
                .frame(height: 26)
            Text(item.title)
                .font(SkeuoFont.tabLabel())
                .lineLimit(1)
        }
        .foregroundStyle(selected ? SkeuoColor.textOnDark : Color(white: 0.66))
        .scaleEffect(selected ? 1.03 : 1)
        .frame(maxWidth: .infinity)
        .frame(height: SkeuoMetrics.tabBarHeight)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(SkeuoSurface.tabSelected)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.28), lineWidth: SkeuoMetrics.hairline)
                    )
                    .padding(.horizontal, 2)
                    .padding(.vertical, 2)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if selected {
                onReselect?(index)
            } else {
                selection = index
            }
        }
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - 迷你播放条

/// 标签栏上方那条深色播放条：小封面、歌名艺人、暂停、下一首。点整条进播放页。
public struct SkeuoMiniPlayerBar: View {
    public var title: String
    public var artist: String
    public var artwork: Image?
    public var isPlaying: Bool
    public var onTap: () -> Void
    public var onPlayPause: () -> Void
    public var onNext: () -> Void

    public init(
        title: String,
        artist: String,
        artwork: Image? = nil,
        isPlaying: Bool,
        onTap: @escaping () -> Void = {},
        onPlayPause: @escaping () -> Void = {},
        onNext: @escaping () -> Void = {}
    ) {
        self.title = title
        self.artist = artist
        self.artwork = artwork
        self.isPlaying = isPlaying
        self.onTap = onTap
        self.onPlayPause = onPlayPause
        self.onNext = onNext
    }

    public var body: some View {
        HStack(spacing: 10) {
            artworkThumb
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(SkeuoFont.rowTitle())
                    .foregroundStyle(SkeuoColor.textOnDark)
                    .lineLimit(1)
                Text(artist)
                    .font(SkeuoFont.rowDetail())
                    .foregroundStyle(SkeuoColor.textOnDarkSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            Button(action: onPlayPause) {
                Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(SkeuoColor.textOnDark)
                    .frame(width: 42, height: 40)
            }
            .buttonStyle(.plain)
            Button(action: onNext) {
                Image(systemName: "forward.fill")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(SkeuoColor.textOnDark)
                    .frame(width: 42, height: 40)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 8)
        .frame(height: SkeuoMetrics.miniBarHeight)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [Color(white: 0.26), Color(white: 0.12)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.white.opacity(0.18))
                .frame(height: SkeuoMetrics.hairline)
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }

    @ViewBuilder
    private var artworkThumb: some View {
        Group {
            if let artwork {
                artwork.resizable().scaledToFill()
            } else {
                LinearGradient(
                    colors: [Color(white: 0.45), Color(white: 0.28)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .overlay {
                    Image(systemName: "music.note")
                        .font(.system(size: 14))
                        .foregroundStyle(Color(white: 0.7))
                }
            }
        }
        .frame(width: 34, height: 34)
        .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
        .skeuoBevel(cornerRadius: 2, light: 0.35, dark: 0.5)
    }
}

// MARK: - 状态栏沉浸

/// 盖住系统状态栏区域的深色金属条，和导航栏顶端相接。
/// 放在根 ZStack 的最上层，状态栏图标由 Info.plist 的 LightContent 统一成白色。
public struct SkeuoStatusBarChrome: View {
    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            let height = proxy.safeAreaInsets.top > 0
                ? proxy.safeAreaInsets.top
                : SkeuoMetrics.safeAreaTop
            LinearGradient(
                colors: [Color(white: 0.02), Color(white: 0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.white.opacity(0.22))
                    .frame(height: SkeuoMetrics.hairline)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }
}
