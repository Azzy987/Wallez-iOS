import Foundation

/// App Group bridge for widgets, Live Activities, and App Intents.
enum WidgetDataStore {
    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: AppGroupConfig.suiteName)
    }

    private static func dataURL(for key: String) -> URL? {
        AppGroupConfig.containerURL?.appendingPathComponent("\(key).json")
    }

    static func saveWallOfDay(_ snapshot: WallpaperSnapshot) {
        save(snapshot, key: AppGroupConfig.wallOfDayKey)
    }

    static func loadWallOfDay() -> WallpaperSnapshot? {
        load(WallpaperSnapshot.self, key: AppGroupConfig.wallOfDayKey)
    }

    static func saveDiscoverCarousel(_ state: DiscoverCarouselState) {
        save(state, key: AppGroupConfig.discoverCarouselKey)
    }

    static func loadDiscoverCarousel() -> DiscoverCarouselState? {
        load(DiscoverCarouselState.self, key: AppGroupConfig.discoverCarouselKey)
    }

    static func saveChronoWallpaper(_ snapshot: WallpaperSnapshot) {
        save(snapshot, key: AppGroupConfig.chronoWallpaperKey)
    }

    static func loadChronoWallpaper() -> WallpaperSnapshot? {
        load(WallpaperSnapshot.self, key: AppGroupConfig.chronoWallpaperKey)
    }

    static func saveFavorites(_ snapshots: [WallpaperSnapshot]) {
        save(snapshots, key: AppGroupConfig.favoritesKey)
    }

    static func loadFavorites() -> [WallpaperSnapshot] {
        load([WallpaperSnapshot].self, key: AppGroupConfig.favoritesKey) ?? []
    }

    private static func save<T: Encodable>(_ value: T, key: String) {
        guard let url = dataURL(for: key) else { return }
        do {
            let data = try JSONEncoder().encode(value)
            try data.write(to: url, options: .atomic)
            defaults?.set(Date(), forKey: "\(key)_updated")
        } catch {
            print("WidgetDataStore save failed: \(error)")
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let url = dataURL(for: key),
              FileManager.default.fileExists(atPath: url.path) else { return nil }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode(type, from: data)
        } catch {
            print("WidgetDataStore load failed: \(error)")
            return nil
        }
    }
}
