import WidgetKit
import SwiftUI

struct WallOfDayEntry: TimelineEntry {
    let date: Date
    let wallpaper: WallpaperSnapshot?
}

struct WallOfDayProvider: TimelineProvider {
    func placeholder(in context: Context) -> WallOfDayEntry {
        WallOfDayEntry(date: Date(), wallpaper: sampleSnapshot)
    }

    func getSnapshot(in context: Context, completion: @escaping (WallOfDayEntry) -> Void) {
        completion(WallOfDayEntry(date: Date(), wallpaper: WidgetDataStore.loadWallOfDay() ?? sampleSnapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WallOfDayEntry>) -> Void) {
        let wallpaper = WidgetDataStore.loadWallOfDay() ?? sampleSnapshot
        let entry = WallOfDayEntry(date: Date(), wallpaper: wallpaper)
        let nextUpdate = Calendar.current.date(byAdding: .hour, value: 6, to: Date()) ?? Date().addingTimeInterval(21600)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }

    private var sampleSnapshot: WallpaperSnapshot {
        WallpaperSnapshot(
            id: "sample",
            name: "Wall of the Day",
            thumbnailURL: "",
            imageURL: ""
        )
    }
}

struct WallOfDayWidgetView: View {
    var entry: WallOfDayEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content
        .widgetURL(URL(string: "wallez://wallpaper/\(entry.wallpaper?.id ?? "")"))
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            Image(systemName: "photo.on.rectangle.angled")
                .font(.title3.weight(.semibold))
                .widgetAccentable()
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("Wall of the Day")
                    .font(.caption2.weight(.semibold))
                Text(entry.wallpaper?.name ?? "Open Wallez")
                    .font(.caption)
                    .lineLimit(1)
            }
        case .accessoryInline:
            Text("Wall of the Day: \(entry.wallpaper?.name ?? "Wallez")")
        default:
            imageWidget
        }
    }

    private var imageWidget: some View {
        ZStack(alignment: .bottomLeading) {
            if let url = entry.wallpaper.flatMap({ URL(string: $0.displayImageURL(at: entry.date)) }) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        placeholder
                    }
                }
            } else {
                placeholder
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Wall of the Day")
                    .font(.caption2.weight(.semibold))
                Text(entry.wallpaper?.name ?? "Wallez")
                    .font(.caption.bold())
                    .lineLimit(1)
            }
            .foregroundColor(.white)
            .padding(10)
            .background(.black.opacity(0.45))
        }
    }

    private var placeholder: some View {
        LinearGradient(colors: [.teal, .black], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct WallOfDayWidget: Widget {
    let kind = WidgetKind.wallOfDay

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: WallOfDayProvider()) { entry in
            WallOfDayWidgetView(entry: entry)
                .wallezWidgetBackground()
        }
        .configurationDisplayName("Wall of the Day")
        .description("Today's featured wallpaper from Wallez.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}
