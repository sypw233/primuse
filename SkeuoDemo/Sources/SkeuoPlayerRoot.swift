import Combine
import SwiftUI
import SkeuoUI

/// 一个能用手指走完的 iOS 5 播放器外壳：五个标签、搜索、列表、专辑网格、
/// Cover Flow、迷你条、正在播放。数据是内存里的示例，但交互（播放/暂停、
/// 上一首/下一首、搓擦、音量、切标签、进播放页）都是真的。
struct SkeuoPlayerRoot: View {
    @StateObject private var player = DemoPlayer()
    @State private var tab = 2
    @State private var search = ""
    @State private var showNowPlaying = false
    @State private var coverIndex = 0

    private let ticker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    init() {
        let screen = ProcessInfo.processInfo.environment["SKEUO_SCREEN"] ?? "songs"
        _tab = State(initialValue: screen == "albums" ? 3 : 2)
        _showNowPlaying = State(initialValue: screen == "nowplaying")
    }

    private var filteredSongs: [DemoSong] {
        guard !search.isEmpty else { return player.songs }
        return player.songs.filter {
            $0.title.localizedCaseInsensitiveContains(search)
                || $0.artist.localizedCaseInsensitiveContains(search)
                || $0.album.localizedCaseInsensitiveContains(search)
        }
    }

    private var albums: [SkeuoAlbum] {
        var seen = Set<String>()
        return player.songs.compactMap { song in
            guard seen.insert(song.album).inserted else { return nil }
            return SkeuoAlbum(
                id: song.album,
                title: song.album,
                artist: song.artist,
                tint: DemoPalette.tint(for: song.album)
            )
        }
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                SkeuoNavigationBar(title: navTitle) {
                    EmptyView()
                } trailing: {
                    SkeuoButton(tab == 3 ? "封面流" : "编辑") {}
                }

                content

                if !player.songs.isEmpty {
                    SkeuoMiniPlayerBar(
                        title: player.current.title,
                        artist: player.current.artist,
                        isPlaying: player.isPlaying,
                        onTap: { openPlayer() },
                        onPlayPause: { player.toggle() },
                        onNext: { player.next() }
                    )
                }

                SkeuoTabBar(selection: $tab, items: [
                    SkeuoTabItem(title: "播放列表", systemImage: "music.note.list"),
                    SkeuoTabItem(title: "艺人", systemImage: "person.fill"),
                    SkeuoTabItem(title: "歌曲", systemImage: "music.note"),
                    SkeuoTabItem(title: "专辑", systemImage: "opticaldisc"),
                    SkeuoTabItem(title: "更多", systemImage: "ellipsis")
                ])
            }
            .background(SkeuoColor.listBackground)

            if showNowPlaying {
                NowPlayingScreen(player: player, onBack: closePlayer, onQueue: {})
                    .transition(.move(edge: .bottom))
                    .zIndex(3)
            }

            SkeuoStatusBarChrome()
                .zIndex(4)
        }
        .preferredColorScheme(.dark)
        .onReceive(ticker) { _ in player.tick() }
    }

    private var navTitle: String {
        switch tab {
        case 0: return "播放列表"
        case 1: return "艺人"
        case 2: return "歌曲"
        case 3: return "专辑"
        default: return "更多"
        }
    }

    private func openPlayer() {
        withAnimation(.easeOut(duration: 0.28)) { showNowPlaying = true }
    }

    private func closePlayer() {
        withAnimation(.easeIn(duration: 0.22)) { showNowPlaying = false }
    }

    @ViewBuilder
    private var content: some View {
        switch tab {
        case 0:
            playlists
        case 1:
            artists
        case 2:
            songs
        case 3:
            albumPage
        default:
            more
        }
    }

    // MARK: 歌曲

    private var songs: some View {
        VStack(spacing: 0) {
            SkeuoSearchStrip {
                HStack(spacing: 8) {
                    SkeuoSearchField(text: $search, placeholder: "搜索歌曲")
                    SkeuoButton("取消", kind: .glass) { search = "" }
                        .frame(width: 54)
                }
            }

            HStack(spacing: 0) {
                SkeuoList {
                    ForEach(Array(filteredSongs.enumerated()), id: \.element.id) { i, song in
                        SkeuoListRow(
                            title: song.title,
                            detail: timecode(song.seconds),
                            isPlaying: song.id == player.current.id,
                            showsSeparator: i < filteredSongs.count - 1
                        ) {
                            player.play(song)
                            openPlayer()
                        }
                    }
                }
                if search.isEmpty {
                    SkeuoIndexRail(letters: Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ").map(String.init)) { _ in }
                        .frame(width: 14)
                }
            }
        }
    }

    // MARK: 专辑

    private var albumPage: some View {
        ScrollView {
            VStack(spacing: 0) {
                SkeuoAlbumGrid(albums: albums) { album in
                    if let song = player.songs.first(where: { $0.album == album.title }) {
                        player.play(song)
                        openPlayer()
                    }
                }
                Rectangle()
                    .fill(SkeuoColor.separator)
                    .frame(height: SkeuoMetrics.hairline)
                SkeuoCoverFlow(albums: albums, selection: $coverIndex) { album in
                    if let song = player.songs.first(where: { $0.album == album.title }) {
                        player.play(song)
                        openPlayer()
                    }
                }
                .frame(height: 340)
                .background(Color.black)
            }
        }
    }

    // MARK: 艺人

    private var artists: some View {
        ScrollView {
            SkeuoList {
                let names = Array(Set(player.songs.map(\.artist))).sorted()
                ForEach(Array(names.enumerated()), id: \.element) { i, name in
                    SkeuoListRow(
                        title: name,
                        detail: "\(player.songs.filter { $0.artist == name }.count) 首",
                        showsSeparator: i < names.count - 1
                    ) {
                        if let song = player.songs.first(where: { $0.artist == name }) {
                            player.play(song)
                            openPlayer()
                        }
                    }
                }
            }
        }
    }

    // MARK: 播放列表

    private var playlists: some View {
        ScrollView {
            SkeuoList {
                SkeuoListSection("播放列表") {
                    SkeuoListRow(title: "全部歌曲", detail: "\(player.songs.count) 首", showsChevron: true, showsSeparator: true) {}
                    SkeuoListRow(title: "最近添加", detail: "6 首", showsChevron: true, showsSeparator: true) {}
                    SkeuoListRow(title: "我的最爱", detail: "12 首", showsChevron: true, showsSeparator: false) {}
                }
                SkeuoListSection("智能播放列表") {
                    SkeuoListRow(title: "最近播放", detail: "25 首", showsChevron: true, showsSeparator: true) {}
                    SkeuoListRow(title: "最常播放", detail: "25 首", showsChevron: true, showsSeparator: false) {}
                }
            }
        }
    }

    // MARK: 更多

    private var more: some View {
        ScrollView {
            SkeuoList {
                SkeuoListSection("播放") {
                    SkeuoListRow(title: "随机播放", detail: player.shuffle ? "开" : "关", showsChevron: true, showsSeparator: true) {
                        player.shuffle.toggle()
                    }
                    SkeuoListRow(title: "重复", detail: player.repeatMode ? "全部" : "关", showsChevron: true, showsSeparator: false) {
                        player.repeatMode.toggle()
                    }
                }
                SkeuoListSection("资料库") {
                    SkeuoListRow(title: "歌曲", detail: "\(player.songs.count)", showsChevron: true, showsSeparator: true) { tab = 2 }
                    SkeuoListRow(title: "专辑", detail: "\(albums.count)", showsChevron: true, showsSeparator: true) { tab = 3 }
                    SkeuoListRow(title: "艺人", detail: "\(Set(player.songs.map(\.artist)).count)", showsChevron: true, showsSeparator: false) { tab = 1 }
                }
            }
        }
    }

    private func timecode(_ seconds: Double) -> String {
        let s = Int(seconds.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// MARK: - 正在播放

private struct NowPlayingScreen: View {
    @ObservedObject var player: DemoPlayer
    var onBack: () -> Void
    var onQueue: () -> Void

    @State private var scrub: Double = 0

    var body: some View {
        VStack(spacing: 0) {
            SkeuoNavigationBar(title: player.current.title, artist: player.current.artist, album: player.current.album) {
                SkeuoBackButton("返回", action: onBack)
            } trailing: {
                SkeuoButton(systemImage: "list.bullet", kind: .glass, action: onQueue)
                    .frame(width: 42)
            }

            DemoArtwork(album: player.current.album)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: .infinity)

            Spacer(minLength: 4)

            panel
                .padding(.horizontal, 6)
                .padding(.bottom, 6)
        }
        .background(SkeuoColor.nowPlayingBase.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var panel: some View {
        VStack(spacing: 6) {
            queueRow

            SkeuoProgressBar(
                progress: Binding(
                    get: { scrub == 0 ? player.progress : scrub },
                    set: { scrub = $0 }
                ),
                elapsed: player.elapsed,
                remaining: player.remaining
            ) { editing in
                if !editing {
                    player.progress = scrub
                    scrub = 0
                }
            }

            actionRow

            transportRow

            SkeuoVolumeBar(volume: $player.volume)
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
            Button { player.previous() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(SkeuoColor.textOnDarkSecondary)
            }
            .buttonStyle(.plain)

            Text("\(player.index + 1) / \(player.songs.count)")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(SkeuoColor.textOnDarkSecondary)
                .monospacedDigit()

            Button { player.next() } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(SkeuoColor.textOnDarkSecondary)
            }
            .buttonStyle(.plain)
        }
        .frame(height: 14)
    }

    private var actionRow: some View {
        HStack(spacing: 0) {
            actionButton("repeat", "重复", active: player.repeatMode) { player.repeatMode.toggle() }
            actionButton("heart", "喜欢", active: false) {}
            actionButton("atom", "Genius", active: false) {}
            actionButton("shuffle", "随机", active: player.shuffle) { player.shuffle.toggle() }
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
            transport("backward.end.fill", size: 24) { player.previous() }
            playButton
            transport("forward.end.fill", size: 24) { player.next() }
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
        Button { player.toggle() } label: {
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
}
