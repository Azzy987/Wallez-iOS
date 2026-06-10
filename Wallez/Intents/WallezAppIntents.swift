import AppIntents
import WidgetKit

@available(iOS 17.0, *)
struct SetChronoWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Set Chrono Wallpaper"
    static var description = IntentDescription("Apply the current Chrono phase wallpaper.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Wallpaper ID")
    var wallpaperID: String

    init() {}

    init(wallpaperID: String) {
        self.wallpaperID = wallpaperID
    }

    func perform() async throws -> some IntentResult {
        UserDefaults(suiteName: AppGroupConfig.suiteName)?.set(
            "wallez://wallpaper/\(wallpaperID)?chrono=1",
            forKey: "pendingDeepLink"
        )
        return .result()
    }
}

@available(iOS 17.0, *)
struct StartWallOfDayActivityIntent: AppIntent {
    static var title: LocalizedStringResource = "Pin Wall of the Day"
    static var description = IntentDescription("Show today's wallpaper on the Dynamic Island.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "Wallpaper ID")
    var wallpaperID: String

    init() {}

    init(wallpaperID: String) {
        self.wallpaperID = wallpaperID
    }

    func perform() async throws -> some IntentResult {
        if let snapshot = WidgetDataStore.loadWallOfDay(), snapshot.id == wallpaperID {
            WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.wallOfDay)
        }
        return .result()
    }
}

@available(iOS 17.0, *)
struct WallezAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: OpenTodaysWallpaperIntent(),
            phrases: [
                "Open today's wall in \(.applicationName)",
                "Show my daily wallpaper in \(.applicationName)"
            ],
            shortTitle: "Today",
            systemImageName: "sparkles.rectangle.stack"
        )
        AppShortcut(
            intent: OpenDiscoverIntent(),
            phrases: [
                "Browse wallpapers in \(.applicationName)",
                "Open \(.applicationName) discover"
            ],
            shortTitle: "Discover",
            systemImageName: "photo.on.rectangle.angled"
        )
    }
}

@available(iOS 17.0, *)
struct OpenTodaysWallpaperIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Today's Wallpaper"
    static var description = IntentDescription("Open the current Wall of the Day in Wallez.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        let deepLink: String
        if let snapshot = WidgetDataStore.loadWallOfDay() {
            deepLink = "wallez://wallpaper/\(snapshot.id)"
        } else {
            deepLink = "wallez://discover"
        }
        UserDefaults(suiteName: AppGroupConfig.suiteName)?.set(deepLink, forKey: "pendingDeepLink")
        return .result()
    }
}

@available(iOS 17.0, *)
struct OpenDiscoverIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Discover"
    static var description = IntentDescription("Open Wallez to browse wallpaper collections.")
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        UserDefaults(suiteName: AppGroupConfig.suiteName)?.set("wallez://discover", forKey: "pendingDeepLink")
        return .result()
    }
}
