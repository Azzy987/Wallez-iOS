import Foundation

enum AppGroupConfig {
    static let suiteName = "group.com.droidates.Wallez"

    static let wallOfDayKey = "wallOfDay"
    static let discoverCarouselKey = "discoverCarousel"
    static let carouselIndexKey = "carouselIndex"
    static let chronoWallpaperKey = "chronoWallpaper"
    static let favoritesKey = "widgetFavorites"

    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: suiteName)
    }
}

enum WidgetKind {
    static let wallOfDay = "WallOfDayWidget"
    static let discoverCarousel = "DiscoverCarouselWidget"
    static let chronoClock = "ChronoClockWidget"
    static let favorites = "FavoritesWidget"
}
