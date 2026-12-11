import SwiftUI
import Observation

// 仅用于编译校验：这些类型在主工程里由 Primuse 提供。
struct Song: Identifiable {
    var id: String
    var title: String
    var albumTitle: String?
    var artistName: String?
    var coverArtFileName: String?
}

@MainActor @Observable
final class AudioPlayerService {
    var currentSong: Song?
    var isPlaying = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
}

extension AudioPlayerService {
    func togglePlayPause() {}
    func seek(to time: TimeInterval, startPlaying: Bool?) {}
    func handleRemotePreviousTrackCommand() -> Bool { false }
    func advanceToNextIndex(respectsRepeatOne: Bool) -> Bool { false }
}

struct HomeView {
    final class Model: ObservableObject {}
}

struct ContentView: View {
    init(homeModel: HomeView.Model) {}
    var body: some View { EmptyView() }
}

struct CachedArtworkView: View {
    var coverRef: String?
    var songID: String?
    var size: CGFloat?
    var cornerRadius: CGFloat = 0
    var isPlaying = true
    var loadsHighResolution = true
    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(Color.gray)
            .frame(width: size, height: size)
    }
}

private struct PMIsPhoneIdiomKey: EnvironmentKey {
    static let defaultValue = false
}
extension EnvironmentValues {
    var pmIsPhoneIdiom: Bool {
        get { self[PMIsPhoneIdiomKey.self] }
        set { self[PMIsPhoneIdiomKey.self] = newValue }
    }
}

@MainActor @Observable
final class MusicLibraryStub {
    var revision = 0
}

@MainActor @Observable
final class SourceManagerStub {
    var revision = 0
}

@MainActor
final class AppServices {
    static let shared = AppServices()
    let playerService = AudioPlayerService()
    let musicLibrary = MusicLibraryStub()
    let sourceManager = SourceManagerStub()
}
