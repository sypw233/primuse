import SwiftUI
import SkeuoUI
import UIKit

/// iOS 5 外观层：系统导航栏 / 标签栏换成 2011 年的金属皮，并在所有页面之上
/// 挂一个用真实播放数据驱动的 Skeuo 播放页。ContentVIew 本身不动，功能全部保留。
struct SkeuoIOS5Root: View {
    let homeModel: HomeView.Model

    @Environment(AudioPlayerService.self) private var player
    @AppStorage("primuse.navigation.selectedTab.v1") private var selectedTab = 0
    @State private var showPlayer = false

    var body: some View {
        ContentView(homeModel: homeModel)
            .tint(SkeuoColor.accent)
            .environment(\.defaultMinListRowHeight, SkeuoMetrics.rowHeight)
            .environment(\.font, .custom("HelveticaNeue", size: 17))
            .toolbar(.hidden, for: .tabBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                SkeuoTabBar(
                    selection: $selectedTab,
                    items: [
                        .init(title: "首页", systemImage: "house.fill"),
                        .init(title: "资料库", systemImage: "music.note.list"),
                        .init(title: "搜索", systemImage: "magnifyingglass"),
                        .init(title: "设置", systemImage: "gearshape.fill")
                    ],
                    onReselect: { tab in
                        if tab == selectedTab { selectedTab = tab }
                    }
                )
            }
            .environment(\.pmIsPhoneIdiom, UIDevice.current.userInterfaceIdiom == .phone)
            .environment(AppServices.shared.playerService)
            .environment(AppServices.shared.musicLibrary)
            .environment(AppServices.shared.sourceManager)
            .overlay(alignment: .bottomTrailing) {
                if player.currentSong != nil {
                    floatingNowPlaying
                }
            }
            .fullScreenCover(isPresented: $showPlayer) {
                SkeuoRealNowPlaying(player: player)
                    .environment(AppServices.shared.playerService)
                    .environment(AppServices.shared.musicLibrary)
                    .environment(AppServices.shared.sourceManager)
            }
            .overlay(alignment: .top) { SkeuoStatusBarChrome() }
            .animation(.easeOut(duration: 0.22), value: player.currentSong?.id)
            .onAppear { SkeuoIOS5Appearance.apply() }
    }

    private var floatingNowPlaying: some View {
        Button { showPlayer = true } label: {
            ZStack(alignment: .bottomTrailing) {
                CachedArtworkView(
                    coverRef: player.currentSong?.coverArtFileName,
                    songID: player.currentSong?.id,
                    size: 44,
                    cornerRadius: 3,
                    isPlaying: player.isPlaying
                )
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.7), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.45), radius: 3, y: 2)

                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .background(Circle().fill(Color.black.opacity(0.55)).frame(width: 16, height: 16))
                    .offset(x: 3, y: 3)
            }
        }
        .buttonStyle(SkeuoFloatingPressStyle())
        .transition(.scale(scale: 0.9).combined(with: .opacity))
        .padding(.trailing, 14)
        .padding(.bottom, 96)
        .accessibilityLabel("打开 iOS 5 播放页")
    }
}

/// 真数据播放页：标题、专辑、封面、进度、传输带全部读 AudioPlayerService。
struct SkeuoRealNowPlaying: View {
    let player: AudioPlayerService

    @Environment(\.dismiss) private var dismiss
    @State private var volume: Double = 0.6

    private var song: Song? { player.currentSong }

    var body: some View {
        VStack(spacing: 0) {
            SkeuoNavigationBar(
                title: song?.title ?? "未在播放",
                artist: song?.artistName ?? "",
                album: song?.albumTitle ?? ""
            ) {
                SkeuoBackButton("返回") { dismiss() }
            } trailing: {
                SkeuoButton(systemImage: "list.bullet", kind: .glass) {}
                    .frame(width: 42)
            }

            artwork

            Spacer(minLength: 4)

            panel
                .padding(.horizontal, 6)
                .padding(.bottom, 6)
        }
        .background(SkeuoColor.nowPlayingBase.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var artwork: some View {
        Group {
            if let song {
                CachedArtworkView(
                    coverRef: song.coverArtFileName,
                    songID: song.id,
                    cornerRadius: 1,
                    isPlaying: player.isPlaying,
                    loadsHighResolution: true
                )
            } else {
                SkeuoArtworkPlaceholder(cornerRadius: 1)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipped()
    }

    private var panel: some View {
        VStack(spacing: 6) {
            queueRow

            SkeuoProgressBar(
                progress: Binding(
                    get: { player.duration > 0 ? min(max(player.currentTime / player.duration, 0), 1) : 0 },
                    set: { player.seek(to: $0 * player.duration, startPlaying: nil) }
                ),
                elapsed: timecode(player.currentTime),
                remaining: "-" + timecode(max(0, player.duration - player.currentTime))
            )

            actionRow
            transportRow

            SkeuoVolumeBar(volume: $volume)
                .padding(.horizontal, 2)
                .padding(.bottom, 2)
        }
        .padding(.top, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(SkeuoSurface.panel)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.5), radius: 4, y: 2)
        )
    }

    private var queueRow: some View {
        HStack(spacing: 18) {
            Button { _ = player.handleRemotePreviousTrackCommand() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(SkeuoColor.textOnDarkSecondary)
            }
            .buttonStyle(.plain)

            Text(song.map { $0.title } ?? "—")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(SkeuoColor.textOnDarkSecondary)
                .lineLimit(1)

            Button { _ = player.advanceToNextIndex(respectsRepeatOne: false) } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(SkeuoColor.textOnDarkSecondary)
            }
            .buttonStyle(.plain)
        }
        .frame(height: 14)
        .padding(.horizontal, 10)
    }

    private var actionRow: some View {
        HStack(spacing: 0) {
            actionButton("repeat", "重复", active: false) {}
            actionButton("heart", "喜欢", active: false) {}
            actionButton("atom", "Genius", active: false) {}
            actionButton("shuffle", "随机", active: false) {}
        }
        .padding(.horizontal, 6)
    }

    private func actionButton(_ icon: String, _ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .regular))
                    .frame(height: 21)
                Text(title)
                    .font(.system(size: 9, weight: .medium))
            }
            .foregroundStyle(active ? SkeuoColor.accent : SkeuoColor.textOnDarkSecondary)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var transportRow: some View {
        HStack(spacing: 0) {
            transport("backward.end.fill", size: 24) { _ = player.handleRemotePreviousTrackCommand() }
            playButton
            transport("forward.end.fill", size: 24) { _ = player.advanceToNextIndex(respectsRepeatOne: false) }
            transport("airplayaudio", size: 22) {}
        }
        .frame(height: 62)
        .padding(.horizontal, 12)
    }

    private func transport(_ icon: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(SkeuoColor.textOnDark)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(.plain)
    }

    private var playButton: some View {
        Button { player.togglePlayPause() } label: {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.72), Color(white: 0.46), Color(white: 0.36)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1))
                    .shadow(color: .black.opacity(0.55), radius: 3, y: 1)
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color(white: 0.12))
                    .offset(x: player.isPlaying ? 0 : 2)
            }
            .frame(width: 58, height: 58)
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
    }

    private func timecode(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

private struct SkeuoFloatingPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(configuration.isPressed ? 0.82 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 状态栏沉浸层：用与金属导航栏衔接的深色渐变盖住系统状态栏区域，
/// 让状态栏不再露出页面白底。图标颜色由 Info.plist 的 LightContent 统一。
struct SkeuoStatusBarChrome: View {
    var body: some View {
        GeometryReader { proxy in
            let height = proxy.safeAreaInsets.top > 0 ? proxy.safeAreaInsets.top : SkeuoMetrics.safeAreaTop
            LinearGradient(
                colors: [Color(white: 0.02), Color(white: 0.10)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: height)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.white.opacity(0.22))
                    .frame(height: 0.5)
            }
            .frame(maxWidth: .infinity, alignment: .top)
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
    }
}

enum SkeuoIOS5Appearance {
    @MainActor
    static func apply() {
        let nav = UINavigationBar.appearance()
        let navBackground = gradient([UIColor(white: 0.80, alpha: 1),
                                      UIColor(white: 0.36, alpha: 1),
                                      UIColor(white: 0.18, alpha: 1)], height: 44)
        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundImage = navBackground
        navAppearance.backgroundColor = UIColor(white: 0.22, alpha: 1)
        navAppearance.shadowColor = UIColor(white: 1, alpha: 0.35)
        navAppearance.titleTextAttributes = [
            .foregroundColor: UIColor.white,
            .font: UIFont.boldSystemFont(ofSize: 17),
            .shadow: shadow()
        ]
        navAppearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor.white,
            .shadow: shadow()
        ]
        nav.standardAppearance = navAppearance
        nav.compactAppearance = navAppearance
        nav.scrollEdgeAppearance = navAppearance
        nav.tintColor = .white

        UIBarButtonItem.appearance().setTitleTextAttributes([
            .foregroundColor: UIColor.white,
            .font: UIFont.boldSystemFont(ofSize: 12),
            .shadow: shadow()
        ], for: .normal)

        let tab = UITabBar.appearance()
        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundImage = gradient([UIColor(white: 0.18, alpha: 1),
                                                  UIColor(white: 0.06, alpha: 1)], height: 49)
        tabAppearance.backgroundColor = UIColor(white: 0.12, alpha: 1)
        tabAppearance.shadowColor = UIColor(white: 0, alpha: 0.9)
        for itemAppearance in [tabAppearance.stackedLayoutAppearance,
                               tabAppearance.inlineLayoutAppearance,
                               tabAppearance.compactInlineLayoutAppearance] {
            itemAppearance.normal.iconColor = UIColor(white: 0.66, alpha: 1)
            itemAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor(white: 0.66, alpha: 1)]
            itemAppearance.selected.iconColor = .white
            itemAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.white]
        }
        tab.standardAppearance = tabAppearance
        tab.scrollEdgeAppearance = tabAppearance
        tab.tintColor = UIColor(SkeuoColor.accent)
        tab.unselectedItemTintColor = UIColor(white: 0.66, alpha: 1)

        UISwitch.appearance().onTintColor = UIColor(SkeuoColor.accent)
        UISlider.appearance().minimumTrackTintColor = UIColor(SkeuoColor.accent)
        UISlider.appearance().maximumTrackTintColor = UIColor(white: 0.78, alpha: 1)
        UISlider.appearance().thumbTintColor = .white
        UISegmentedControl.appearance().selectedSegmentTintColor = UIColor(SkeuoColor.accent)
        UISegmentedControl.appearance().setTitleTextAttributes([.foregroundColor: UIColor.white], for: .selected)
        UISegmentedControl.appearance().setTitleTextAttributes([.foregroundColor: UIColor(white: 0.2, alpha: 1)], for: .normal)
        UIPageControl.appearance().currentPageIndicatorTintColor = UIColor(SkeuoColor.accent)
        UIPageControl.appearance().pageIndicatorTintColor = UIColor(white: 0.72, alpha: 1)
        UISearchBar.appearance().barTintColor = UIColor(white: 0.72, alpha: 1)
        UISearchBar.appearance().tintColor = UIColor(SkeuoColor.accent)
        UITableView.appearance().separatorColor = UIColor(white: 0.86, alpha: 1)
        UIToolbar.appearance().setBackgroundImage(gradient([UIColor(white: 0.72, alpha: 1),
                                                            UIColor(white: 0.40, alpha: 1)], height: 44),
                                                 forToolbarPosition: .any, barMetrics: .default)
    }

    private static func shadow() -> NSShadow {
        let shadow = NSShadow()
        shadow.shadowColor = UIColor.black.withAlphaComponent(0.55)
        shadow.shadowOffset = CGSize(width: 0, height: -1)
        shadow.shadowBlurRadius = 1
        return shadow
    }

    private static func gradient(_ colors: [UIColor], height: CGFloat) -> UIImage {
        let size = CGSize(width: 1, height: height)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let cg = ctx.cgContext
            let space = CGColorSpaceCreateDeviceRGB()
            let cgColors = colors.map(\.cgColor) as CFArray
            if let g = CGGradient(colorsSpace: space, colors: cgColors, locations: nil) {
                cg.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
        }
    }
}
