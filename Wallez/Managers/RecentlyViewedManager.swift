import Foundation
import SwiftUI

struct RecentlyViewedEntry: Codable, Identifiable, Equatable {
    let id: String
    let wallpaperName: String
    let thumbnail: String
    let imageUrl: String
    let viewedAt: Date
    let colors: [String]
    let source: String
    let dimensions: String
    let size: String
    let downloads: Int
    let views: Int

    init(from wallpaper: Wallpaper) {
        id = wallpaper.id
        wallpaperName = wallpaper.wallpaperName
        thumbnail = wallpaper.thumbnail
        imageUrl = wallpaper.imageUrl
        viewedAt = Date()
        colors = wallpaper.colors
        source = wallpaper.source
        dimensions = wallpaper.dimensions
        size = wallpaper.size
        downloads = wallpaper.downloads
        views = wallpaper.views
    }

    /// Legacy entries without metadata fields.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        wallpaperName = try container.decode(String.self, forKey: .wallpaperName)
        thumbnail = try container.decode(String.self, forKey: .thumbnail)
        imageUrl = try container.decode(String.self, forKey: .imageUrl)
        viewedAt = try container.decode(Date.self, forKey: .viewedAt)
        colors = try container.decodeIfPresent([String].self, forKey: .colors) ?? []
        source = try container.decodeIfPresent(String.self, forKey: .source) ?? ""
        dimensions = try container.decodeIfPresent(String.self, forKey: .dimensions) ?? ""
        size = try container.decodeIfPresent(String.self, forKey: .size) ?? ""
        downloads = try container.decodeIfPresent(Int.self, forKey: .downloads) ?? 0
        views = try container.decodeIfPresent(Int.self, forKey: .views) ?? 0
    }

    func toWallpaper() -> Wallpaper {
        let stub = Wallpaper(
            id: id,
            data: [
                "wallpaperName": wallpaperName,
                "thumbnail": thumbnail,
                "imageUrl": imageUrl,
                "timestamp": viewedAt,
                "category": [],
                "colors": colors,
                "tags": [],
                "views": views,
                "downloads": downloads,
                "source": source,
                "dimensions": dimensions,
                "size": size
            ]
        )
        return FirebaseManager.shared.resolvedWallpaper(matching: stub)
    }
}

@MainActor
final class RecentlyViewedManager: ObservableObject {
    static let shared = RecentlyViewedManager()

    @Published private(set) var entries: [RecentlyViewedEntry] = []

    private let storageKey = "recently_viewed_wallpapers"
    private let maxEntries = 50

    private init() {
        load()
    }

    func recordView(_ wallpaper: Wallpaper) {
        guard !wallpaper.id.isEmpty else { return }

        entries.removeAll { $0.id == wallpaper.id }
        entries.insert(RecentlyViewedEntry(from: wallpaper), at: 0)

        if entries.count > maxEntries {
            entries = Array(entries.prefix(maxEntries))
        }

        save()
    }

    func clearAll() {
        entries = []
        save()
    }

    var wallpapers: [Wallpaper] {
        entries.map { $0.toWallpaper() }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([RecentlyViewedEntry].self, from: data) else {
            entries = []
            return
        }
        entries = decoded
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }
}
