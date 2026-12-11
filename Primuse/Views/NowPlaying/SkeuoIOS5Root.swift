import SwiftUI
#if os(iOS)
import PrimuseKit
import SkeuoUI
import UIKit
#endif

#if os(iOS)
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
                        .init(title: String(localized: "home_title"), systemImage: "house.fill"),
                        .init(title: String(localized: "library_title"), systemImage: "music.note.list"),
                        .init(title: String(localized: "search_title"), systemImage: "magnifyingglass"),
                        .init(title: String(localized: "settings_title"), systemImage: "gearshape.fill")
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
            .animation(SkeuoMotion.panel, value: player.currentSong?.id)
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
        .accessibilityLabel(String(localized: "now_playing"))
    }
}

/// 真数据播放页：标题、专辑、封面、进度、传输带全部读 AudioPlayerService。
struct SkeuoRealNowPlaying: View {
    let player: AudioPlayerService

    @Environment(\.dismiss) private var dismiss
    @Environment(MusicLibrary.self) private var library
    @State private var libraryActions = NowPlayingLibraryActions()
    @State private var showsQueue = false

    private var song: PrimuseKit.Song? { player.currentSong }
    private var likeState: SongLikeState { NowPlayingLikeDislike.state(player: player, library: library) }
    private var supportsPlaybackModes: Bool { !player.isLiveRadio && !player.currentItemIsSpokenWord }

    var body: some View {
        VStack(spacing: 0) {
            SkeuoNavigationBar(
                title: song?.title ?? String(localized: "now_playing"),
                artist: song?.artistName ?? "",
                album: song?.albumTitle ?? ""
            ) {
                SkeuoBackButton(String(localized: "back")) { dismiss() }
            } trailing: {
                SkeuoButton(
                    systemImage: "list.bullet",
                    kind: .glass,
                    isEnabled: player.queueCount > 0
                ) { showsQueue = true }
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
        .sheet(isPresented: $showsQueue) {
            QueueView(player: player)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .nowPlayingLibraryActionAlert(libraryActions)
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

            volumeRow.padding(.horizontal, 2).padding(.bottom, 2)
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
            actionButton(
                player.repeatMode == .one ? "repeat.1" : "repeat",
                String(localized: "repeat"),
                active: player.repeatMode != .off,
                isEnabled: supportsPlaybackModes,
                action: cycleRepeatMode
            )
            actionButton(
                likeState.symbol(style: LikeSymbolStyle.current),
                String(localized: "player_controls_action_like_dislike"),
                active: likeState == .liked,
                isEnabled: song != nil,
                activeTint: .red,
                action: toggleLike
            )
            actionButton(
                "list.bullet",
                String(localized: "queue"),
                active: showsQueue,
                isEnabled: player.queueCount > 0
            ) { showsQueue = true }
            actionButton(
                "shuffle",
                String(localized: "shuffle"),
                active: player.shuffleEnabled,
                isEnabled: supportsPlaybackModes && player.queueCount > 1
            ) { player.shuffleEnabled.toggle() }
        }
        .padding(.horizontal, 6)
    }

    private func actionButton(
        _ icon: String,
        _ title: String,
        active: Bool,
        isEnabled: Bool = true,
        activeTint: Color = SkeuoColor.accent,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .regular))
                    .frame(height: 21)
                Text(title)
                    .font(.system(size: 9, weight: .medium))
            }
            .foregroundStyle(active ? activeTint : SkeuoColor.textOnDarkSecondary)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private var volumeRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "speaker.fill")
                .font(.caption2)
                .foregroundStyle(SkeuoColor.textOnDarkSecondary)
            PlayerOutputVolumeSlider(
                trackStyle: .system,
                fillTint: SkeuoColor.accent,
                fillGradient: [SkeuoColor.accent, SkeuoColor.accentDark]
            )
            .frame(maxWidth: .infinity)
            .frame(height: SystemVolumeSlider.compactHeight)
            Image(systemName: "speaker.wave.3.fill")
                .font(.caption2)
                .foregroundStyle(SkeuoColor.textOnDarkSecondary)
        }
    }

    private func cycleRepeatMode() {
        guard supportsPlaybackModes else { return }
        switch player.repeatMode {
        case .off: player.repeatMode = .all
        case .all: player.repeatMode = .one
        case .one: player.repeatMode = .off
        }
    }

    private func toggleLike() {
        let target: SongLikeState = likeState == .liked ? .neither : .liked
        NowPlayingLikeDislike.select(
            target,
            player: player,
            library: library,
            libraryActions: libraryActions,
            onDislikeUnavailable: {}
        )
    }

    private var transportRow: some View {
        HStack(spacing: 0) {
            transport("backward.end.fill", size: 24) { _ = player.handleRemotePreviousTrackCommand() }
            playButton
            transport("forward.end.fill", size: 24) { _ = player.advanceToNextIndex(respectsRepeatOne: false) }
            AirPlayButton(glyphFont: .system(size: 22, weight: .semibold))
                .frame(maxWidth: .infinity)
                .frame(height: 62)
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
            .animation(SkeuoMotion.press, value: configuration.isPressed)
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

#endif

