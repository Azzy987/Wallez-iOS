import Foundation

struct WallpaperSnapshot: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let thumbnailURL: String
    let imageURL: String
    let isChrono: Bool
    let isPro: Bool
    let chronoPhases: [ChronoPhase]

    init(
        id: String,
        name: String,
        thumbnailURL: String,
        imageURL: String,
        isChrono: Bool = false,
        isPro: Bool = false,
        chronoPhases: [ChronoPhase] = []
    ) {
        self.id = id
        self.name = name
        self.thumbnailURL = thumbnailURL
        self.imageURL = imageURL
        self.isChrono = isChrono
        self.isPro = isPro
        self.chronoPhases = chronoPhases
    }

    func displayImageURL(at date: Date = Date()) -> String {
        guard isChrono, !chronoPhases.isEmpty else { return imageURL }
        let hour = Calendar.current.component(.hour, from: date)
        return chronoPhases.first(where: { $0.contains(hour: hour) })?.imageUrl ?? imageURL
    }

    func nextPhaseBoundary(after date: Date = Date()) -> Date? {
        guard isChrono, !chronoPhases.isEmpty else { return nil }
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        guard let current = chronoPhases.first(where: { $0.contains(hour: hour) }) else { return nil }
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.minute = 0
        components.second = 0
        components.hour = current.endHour
        guard let boundary = calendar.date(from: components) else { return nil }
        if boundary <= date {
            return calendar.date(byAdding: .day, value: 1, to: boundary)
        }
        return boundary
    }
}

struct DiscoverCarouselState: Codable {
    var wallpapers: [WallpaperSnapshot]
    var currentIndex: Int

    mutating func advance() {
        guard !wallpapers.isEmpty else { return }
        currentIndex = (currentIndex + 1) % wallpapers.count
    }

    mutating func rewind() {
        guard !wallpapers.isEmpty else { return }
        currentIndex = (currentIndex - 1 + wallpapers.count) % wallpapers.count
    }

    var current: WallpaperSnapshot? {
        guard !wallpapers.isEmpty, currentIndex < wallpapers.count else { return nil }
        return wallpapers[currentIndex]
    }
}
