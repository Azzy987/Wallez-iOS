import Foundation
import WidgetKit

enum ChronoManager {
    static func phase(for phases: [ChronoPhase], at date: Date = Date()) -> ChronoPhase? {
        guard !phases.isEmpty else { return nil }
        let hour = Calendar.current.component(.hour, from: date)
        if let match = phases.first(where: { $0.contains(hour: hour) }) {
            return match
        }
        return phases.first
    }

    static func nextBoundary(for phases: [ChronoPhase], after date: Date = Date()) -> Date? {
        WallpaperSnapshot(
            id: "temp",
            name: "",
            thumbnailURL: "",
            imageURL: "",
            isChrono: true,
            chronoPhases: phases
        ).nextPhaseBoundary(after: date)
    }

    @MainActor
    static func syncChronoWidget(with wallpaper: Wallpaper) {
        guard wallpaper.isChrono else { return }
        WidgetDataStore.saveChronoWallpaper(wallpaper.snapshot)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.chronoClock)
    }

    @MainActor
    static func syncWallOfDay(with wallpaper: Wallpaper) {
        WidgetDataStore.saveWallOfDay(wallpaper.snapshot)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.wallOfDay)
    }

    @MainActor
    static func syncDiscoverCarousel(with wallpapers: [Wallpaper], currentIndex: Int = 0) {
        let state = DiscoverCarouselState(
            wallpapers: wallpapers.map(\.snapshot),
            currentIndex: currentIndex
        )
        WidgetDataStore.saveDiscoverCarousel(state)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetKind.discoverCarousel)
    }

    static func formattedCountdown(until date: Date) -> String {
        let interval = max(0, date.timeIntervalSinceNow)
        let hours = Int(interval) / 3600
        let minutes = (Int(interval) % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}
