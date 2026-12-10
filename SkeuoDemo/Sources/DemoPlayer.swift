import SwiftUI

// MARK: - 演示数据

struct DemoSong: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let artist: String
    let album: String
    let seconds: Double
}

@MainActor
final class DemoPlayer: ObservableObject {
    @Published var songs: [DemoSong] = [
        .init(title: "Ferry Song", artist: "The Coastline", album: "Low Tide Radio", seconds: 221),
        .init(title: "Greenhouse Morning", artist: "Mira Sol", album: "Glass Garden", seconds: 196),
        .init(title: "Harbour Lights", artist: "The Coastline", album: "Low Tide Radio", seconds: 214),
        .init(title: "Last Train North", artist: "Quiet Machines", album: "Paper Moon", seconds: 228),
        .init(title: "Lights Out Early", artist: "Aurora Field", album: "Low Tide Radio", seconds: 174),
        .init(title: "Long Way Home", artist: "Harbour Lights", album: "Ninth Street", seconds: 246),
        .init(title: "Midnight Weather", artist: "Quiet Machines", album: "Paper Moon", seconds: 262),
        .init(title: "Orchid Wire", artist: "Mira Sol", album: "Glass Garden", seconds: 251),
        .init(title: "Paper Lanterns", artist: "Aurora Field", album: "Low Tide Radio", seconds: 243),
        .init(title: "Quiet Machines", artist: "Quiet Machines", album: "Paper Moon", seconds: 201)
    ]

    @Published var index: Int = 0
    @Published var isPlaying = false
    @Published var progress: Double = 0.18
    @Published var volume: Double = 0.55
    @Published var shuffle = false
    @Published var repeatMode = false

    var current: DemoSong { songs[index] }
    var elapsed: String { timecode(current.seconds * progress) }
    var remaining: String { "-" + timecode(current.seconds * (1 - progress)) }

    func toggle() { isPlaying.toggle() }

    func play(_ song: DemoSong) {
        if let i = songs.firstIndex(where: { $0.id == song.id }) {
            index = i
            progress = 0
            isPlaying = true
        }
    }

    func next() {
        index = (index + 1) % songs.count
        progress = 0
    }

    func previous() {
        if progress > 0.05 {
            progress = 0
        } else {
            index = (index - 1 + songs.count) % songs.count
        }
    }

    /// 由根视图的 Timer 每 0.5 秒调一次，避免在 model 里持有 Timer。
    func tick() {
        guard isPlaying else { return }
        progress += 0.5 / max(current.seconds, 1)
        if progress >= 1 {
            next()
        }
    }

    private func timecode(_ seconds: Double) -> String {
        let s = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}

// MARK: - 封面占位

struct DemoArtwork: View {
    let album: String

    private var palette: [Color] {
        let palettes: [[Color]] = [
            [Color(red: 0.20, green: 0.45, blue: 0.55), Color(red: 0.05, green: 0.12, blue: 0.18)],
            [Color(red: 0.72, green: 0.46, blue: 0.24), Color(red: 0.20, green: 0.10, blue: 0.06)],
            [Color(red: 0.55, green: 0.25, blue: 0.35), Color(red: 0.12, green: 0.05, blue: 0.10)],
            [Color(red: 0.30, green: 0.50, blue: 0.28), Color(red: 0.06, green: 0.12, blue: 0.07)]
        ]
        let seed = abs(album.hashValue) % palettes.count
        return palettes[seed]
    }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                LinearGradient(colors: palette, startPoint: .topLeading, endPoint: .bottomTrailing)
                Text(album.uppercased())
                    .font(.system(size: max(10, proxy.size.width * 0.09), weight: .bold, design: .serif))
                    .foregroundStyle(.white.opacity(0.82))
                    .multilineTextAlignment(.center)
                    .padding(proxy.size.width * 0.08)
            }
        }
        .overlay(Rectangle().strokeBorder(Color.white.opacity(0.35), lineWidth: 1))
    }
}
