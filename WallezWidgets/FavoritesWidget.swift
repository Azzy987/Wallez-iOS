import WidgetKit
import SwiftUI

struct FavoritesEntry: TimelineEntry {
    let date: Date
    let wallpaper: WallpaperSnapshot?
}

struct FavoritesProvider: TimelineProvider {
    func placeholder(in context: Context) -> FavoritesEntry {
        FavoritesEntry(date: Date(), wallpaper: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (FavoritesEntry) -> Void) {
        completion(makeEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FavoritesEntry>) -> Void) {
        let entry = makeEntry()
        let next = Calendar.current.date(byAdding: .hour, value: 3, to: Date()) ?? Date().addingTimeInterval(10800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func makeEntry() -> FavoritesEntry {
        let favorites = WidgetDataStore.loadFavorites()
        let wallpaper = favorites.randomElement()
        return FavoritesEntry(date: Date(), wallpaper: wallpaper)
    }
}

struct FavoritesWidgetView: View {
    var entry: FavoritesEntry

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let wallpaper = entry.wallpaper,
               let url = URL(string: wallpaper.thumbnailURL.isEmpty ? wallpaper.imageURL : wallpaper.thumbnailURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.gray.opacity(0.3)
                    }
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "heart")
                    Text("No favorites yet")
                        .font(.caption2)
                }
                .foregroundColor(.white.opacity(0.7))
            }

            if let wallpaper = entry.wallpaper {
                Text(wallpaper.name)
                    .font(.caption2.bold())
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.black.opacity(0.45))
            }
        }
        .widgetURL(entry.wallpaper.flatMap { URL(string: "wallez://wallpaper/\($0.id)") })
    }
}

struct FavoritesWidget: Widget {
    let kind = WidgetKind.favorites

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FavoritesProvider()) { entry in
            FavoritesWidgetView(entry: entry)
                .wallezWidgetBackground()
        }
        .configurationDisplayName("Favorites")
        .description("A random favorite wallpaper at a glance.")
        .supportedFamilies([.systemSmall])
    }
}
