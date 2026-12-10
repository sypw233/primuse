import BackgroundAssets
import ExtensionFoundation
import StoreKit

/// Lets the system fetch the app's Apple-hosted on-demand asset packs: the
/// karaoke AI vocal model and the offline lyric translation model. The app
/// asks for them through `AssetPackManager`; this extension only has to
/// exist, so the default behaviour is kept.
#if compiler(>=6.2)
@main
struct KaraokeModelDownloader: StoreDownloaderExtension {
    func shouldDownload(_ assetPack: AssetPack) -> Bool {
        true
    }
}
#else
/// Xcode 16 的 BackgroundAssets 还没有 AssetPack / StoreDownloaderExtension，
/// 用空入口保持工程可在旧工具链上编译；Xcode 26 走上面的真实扩展。
@main
struct KaraokeModelDownloader {
    static func main() {}
}
#endif
