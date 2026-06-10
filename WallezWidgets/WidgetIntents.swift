import AppIntents
import WidgetKit

enum WidgetDeepLinkStore {
    private static let pendingKey = "pendingDeepLink"

    static func save(_ urlString: String) {
        UserDefaults(suiteName: AppGroupConfig.suiteName)?.set(urlString, forKey: pendingKey)
    }
}

@available(iOS 17.0, *)
struct NextWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Next Wallpaper"
    static var description = IntentDescription("Show the next wallpaper in the discover widget.")

    func perform() async throws -> some IntentResult {
        var state = WidgetDataStore.loadDiscoverCarousel() ?? DiscoverCarouselState(wallpapers: [], currentIndex: 0)
        state.advance()
        WidgetDataStore.saveDiscoverCarousel(state)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.discoverCarousel)
        return .result()
    }
}

@available(iOS 17.0, *)
struct PreviousWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Previous Wallpaper"
    static var description = IntentDescription("Show the previous wallpaper in the discover widget.")

    func perform() async throws -> some IntentResult {
        var state = WidgetDataStore.loadDiscoverCarousel() ?? DiscoverCarouselState(wallpapers: [], currentIndex: 0)
        state.rewind()
        WidgetDataStore.saveDiscoverCarousel(state)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.discoverCarousel)
        return .result()
    }
}

@available(iOS 17.0, *)
struct OpenWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Wallpaper"
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Wallpaper ID")
    var wallpaperID: String

    init() {}

    init(wallpaperID: String) {
        self.wallpaperID = wallpaperID
    }

    func perform() async throws -> some IntentResult {
        WidgetDeepLinkStore.save("wallez://wallpaper/\(wallpaperID)")
        return .result()
    }
}
