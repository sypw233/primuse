import SwiftUI

// MARK: - 模型

public struct SkeuoAlbum: Identifiable, Hashable {
    public let id: String
    public var title: String
    public var artist: String
    public var artwork: Image?
    /// 没有真实封面时，用这个色相生成一张有色彩的占位封面；nil 则退回灰阶。
    public var tint: Color?

    public init(
        id: String = UUID().uuidString,
        title: String,
        artist: String,
        artwork: Image? = nil,
        tint: Color? = nil
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.artwork = artwork
        self.tint = tint
    }

    public static func == (lhs: SkeuoAlbum, rhs: SkeuoAlbum) -> Bool { lhs.id == rhs.id }
    public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// 没有封面时的占位：深灰渐变 + 一个音符，比纯色块更像当年的默认封面。
public struct SkeuoArtworkPlaceholder: View {
    public var cornerRadius: CGFloat
    public var tint: Color?

    public init(cornerRadius: CGFloat = 2, tint: Color? = nil) {
        self.cornerRadius = cornerRadius
        self.tint = tint
    }

    public var body: some View {
        LinearGradient(
            colors: tint.map { [$0.opacity(0.92), $0.opacity(0.45)] } ?? [Color(white: 0.42), Color(white: 0.22)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            Image(systemName: "music.note")
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(Color(white: 0.72))
        }
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .skeuoBevel(cornerRadius: cornerRadius, light: 0.35, dark: 0.55)
    }
}

// MARK: - 专辑网格

/// 两列专辑网格。封面带细白描边与轻微内阴影，下面两行字——和 iOS 5 专辑页一致。
public struct SkeuoAlbumGrid: View {
    public var albums: [SkeuoAlbum]
    public var columns: Int
    public var onSelect: (SkeuoAlbum) -> Void

    public init(albums: [SkeuoAlbum], columns: Int = 2, onSelect: @escaping (SkeuoAlbum) -> Void = { _ in }) {
        self.albums = albums
        self.columns = columns
        self.onSelect = onSelect
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 16, alignment: .top), count: columns)
    }

    public var body: some View {
        LazyVGrid(columns: gridColumns, spacing: 18) {
            ForEach(albums) { album in
                Button {
                    onSelect(album)
                } label: {
                    VStack(spacing: 4) {
                        artwork(for: album)
                            .aspectRatio(1, contentMode: .fit)
                        Text(album.title)
                            .font(SkeuoFont.rowDetail())
                            .foregroundStyle(SkeuoColor.text)
                            .lineLimit(1)
                        Text(album.artist)
                            .font(.system(size: 11))
                            .foregroundStyle(SkeuoColor.textSecondary)
                            .lineLimit(1)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private func artwork(for album: SkeuoAlbum) -> some View {
        if let image = album.artwork {
            image
                .resizable()
                .scaledToFill()
                .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
                .skeuoBevel(cornerRadius: 2, light: 0.5, dark: 0.5)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        } else {
            SkeuoArtworkPlaceholder(tint: album.tint)
                .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        }
    }
}

// MARK: - Cover Flow

/// 封面流：横向滚动，每张封面按离屏幕中线的距离做透视旋转，中间那张正对屏幕并带倒影。
/// 松手吸附靠 `scrollTargetBehavior(.viewAligned)`。
public struct SkeuoCoverFlow: View {
    public var albums: [SkeuoAlbum]
    @Binding public var selection: Int
    public var onPlay: (SkeuoAlbum) -> Void

    public init(albums: [SkeuoAlbum], selection: Binding<Int>, onPlay: @escaping (SkeuoAlbum) -> Void = { _ in }) {
        self.albums = albums
        self._selection = selection
        self.onPlay = onPlay
    }

    public var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width * 0.68, geo.size.height * 0.62)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: side * 0.22) {
                    ForEach(Array(albums.enumerated()), id: \.element.id) { index, album in
                        cover(album: album, index: index, side: side, containerWidth: geo.size.width)
                            .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                                content
                                    .rotation3DEffect(
                                        .degrees(phase.value * -32),
                                        axis: (x: 0, y: 1, z: 0),
                                        anchor: .center,
                                        perspective: 0.55
                                    )
                                    .scaleEffect(1 - abs(phase.value) * 0.12)
                            }
                    }
                }
                .scrollTargetLayout()
                .padding(.horizontal, (geo.size.width - side) / 2)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: Binding(
                get: { albums.indices.contains(selection) ? albums[selection].id : nil },
                set: { newValue in
                    if let newValue, let index = albums.firstIndex(where: { $0.id == newValue }) {
                        selection = index
                    }
                }
            ))
        }
    }

    private func cover(album: SkeuoAlbum, index: Int, side: CGFloat, containerWidth: CGFloat) -> some View {
        VStack(spacing: 2) {
            Group {
                if let image = album.artwork {
                    image.resizable().scaledToFill()
                } else {
                    SkeuoArtworkPlaceholder(cornerRadius: 1, tint: album.tint)
                }
            }
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 2, style: .continuous))
            .skeuoBevel(cornerRadius: 2, light: 0.5, dark: 0.55)

            // 倒影：同一张图上下翻转，只露一小截并渐隐。
            Group {
                if let image = album.artwork {
                    image.resizable().scaledToFill()
                } else {
                    SkeuoArtworkPlaceholder(cornerRadius: 1, tint: album.tint)
                }
            }
            .frame(width: side, height: side * 0.42)
            .scaleEffect(y: -1, anchor: .top)
            .clipShape(Rectangle())
            .mask(
                LinearGradient(
                    colors: [.white.opacity(0.45), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if index == selection {
                onPlay(album)
            } else {
                withAnimation(.easeOut(duration: 0.28)) { selection = index }
            }
        }
        .id(album.id)
    }
}
