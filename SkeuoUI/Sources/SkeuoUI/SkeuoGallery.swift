import SwiftUI

/// 组件展厅：把所有组件摆在一屏里，用来对照设计稿、走查像素、给新同学看规范。
/// 它只依赖 SkeuoUI 本身，可以直接丢进预览、Demo 工程或 UI 测试。
public struct SkeuoGalleryView: View {
    @State private var tab = 2
    @State private var search = ""
    @State private var progress = 0.42
    @State private var volume = 0.55
    @State private var rating = 4
    @State private var segment = 0
    @State private var isOn = true
    @State private var stepperValue = 3
    @State private var isPlaying = true
    @State private var coverIndex = 0

    private let songs: [(String, String, Bool)] = [
        ("Ferry Song", "3:41", true),
        ("Greenhouse Morning", "3:16", false),
        ("Harbour Lights", "3:34", false),
        ("Last Train North", "3:48", false),
        ("Lights Out Early", "2:54", false),
        ("Long Way Home", "4:06", false),
        ("Midnight Weather", "4:22", false),
        ("Orchid Wire", "4:11", false),
        ("Paper Lanterns", "4:03", false),
        ("Quiet Machines", "3:21", false)
    ]

    private let albums: [SkeuoAlbum] = [
        SkeuoAlbum(id: "a1", title: "Glass Garden", artist: "Mira Sol"),
        SkeuoAlbum(id: "a2", title: "The Coastline", artist: "The Coastline"),
        SkeuoAlbum(id: "a3", title: "Abbey Road", artist: "The Beatles"),
        SkeuoAlbum(id: "a4", title: "Low Tide Radio", artist: "Aurora Field"),
        SkeuoAlbum(id: "a5", title: "Ninth Street", artist: "Harbour Lights"),
        SkeuoAlbum(id: "a6", title: "Paper Moon", artist: "Quiet Machines")
    ]

    public init() {}

    public var body: some View {
        VStack(spacing: 0) {
            SkeuoNavigationBar(title: tab == 2 ? "歌曲" : "专辑") {
                SkeuoBackButton()
            } trailing: {
                SkeuoButton(tab == 2 ? "导入" : "封面流") {}
            }
            .padding(.top, 44)   // 给状态栏留位；真机上用 safeAreaInset 更合适

            ScrollView {
                VStack(spacing: 0) {
                    SkeuoSearchStrip {
                        SkeuoSearchField(text: $search, placeholder: tab == 2 ? "搜索歌曲" : "搜索专辑")
                    }

                    if tab == 2 {
                        songListSection
                    } else {
                        albumSection
                    }

                    componentGallery
                }
            }
            .background(SkeuoColor.listBackground)

            SkeuoMiniPlayerBar(
                title: "Ferry Song",
                artist: "The Coastline",
                isPlaying: isPlaying,
                onPlayPause: { isPlaying.toggle() }
            )

            SkeuoTabBar(selection: $tab, items: [
                SkeuoTabItem(title: "播放列表", systemImage: "music.note.list"),
                SkeuoTabItem(title: "艺人", systemImage: "mic"),
                SkeuoTabItem(title: "歌曲", systemImage: "music.note"),
                SkeuoTabItem(title: "专辑", systemImage: "rectangle.stack"),
                SkeuoTabItem(title: "更多", systemImage: "ellipsis")
            ])
        }
        .background(Color.black)
        .ignoresSafeArea(edges: .bottom)
    }

    private var songListSection: some View {
        SkeuoList {
            ForEach(Array(songs.enumerated()), id: \.offset) { index, song in
                SkeuoListRow(
                    title: song.0,
                    detail: song.1,
                    isPlaying: song.2,
                    showsSeparator: index < songs.count - 1
                ) {}
            }
        }
    }

    private var albumSection: some View {
        VStack(spacing: 0) {
            SkeuoAlbumGrid(albums: albums)
            Divider()

            SkeuoCoverFlow(albums: albums, selection: $coverIndex)
                .frame(height: 340)
                .background(Color.black)
        }
    }

    private var componentGallery: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionLabel("按钮")
            HStack(spacing: 10) {
                SkeuoButton("大号按钮", kind: .blue) {}
                SkeuoButton("小号", kind: .glass) {}
                SkeuoButton("禁用", kind: .blue, isEnabled: false) {}
            }
            .padding(.horizontal, 12)

            sectionLabel("进度条 / 音量")
            SkeuoProgressBar(progress: $progress, elapsed: "1:42", remaining: "-2:39")
                .padding(.vertical, 4)
            SkeuoVolumeBar(volume: $volume)
                .background(Color(white: 0.12))

            sectionLabel("评分")
            SkeuoStarRating(rating: $rating)
                .padding(.horizontal, 12)

            sectionLabel("分段控件 / 开关 / 步进器")
            HStack {
                SkeuoSegmentedControl(selection: $segment, titles: ["列表", "网格"])
                    .frame(width: 150)
                Spacer()
                SkeuoStepper(value: $stepperValue, in: 0...20)
                SkeuoSwitch(isOn: $isOn)
                    .padding(.trailing, 12)
            }

            sectionLabel("控制带")
            SkeuoTransportBand(isPlaying: isPlaying) {
                isPlaying.toggle()
            }
        }
        .padding(.bottom, 16)
        .background(SkeuoSurface.chrome)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(SkeuoFont.sectionHeader())
            .foregroundStyle(SkeuoColor.text)
            .padding(.horizontal, 12)
            .padding(.top, 6)
    }
}

#Preview("组件展厅") {
    SkeuoGalleryView()
}
