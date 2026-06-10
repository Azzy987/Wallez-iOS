import WidgetKit
import SwiftUI

struct ChronoClockEntry: TimelineEntry {
    let date: Date
    let wallpaper: WallpaperSnapshot?
    let phaseName: String
}

struct ChronoClockProvider: TimelineProvider {
    func placeholder(in context: Context) -> ChronoClockEntry {
        ChronoClockEntry(date: Date(), wallpaper: nil, phaseName: "Day")
    }

    func getSnapshot(in context: Context, completion: @escaping (ChronoClockEntry) -> Void) {
        completion(makeEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ChronoClockEntry>) -> Void) {
        let now = Date()
        var entries: [ChronoClockEntry] = [makeEntry(at: now)]

        if let wallpaper = WidgetDataStore.loadChronoWallpaper(),
           let boundary = wallpaper.nextPhaseBoundary(after: now) {
            entries.append(makeEntry(at: boundary))
            completion(Timeline(entries: entries, policy: .after(boundary)))
        } else {
            let next = Calendar.current.date(byAdding: .hour, value: 1, to: now) ?? now.addingTimeInterval(3600)
            completion(Timeline(entries: entries, policy: .after(next)))
        }
    }

    private func makeEntry(at date: Date) -> ChronoClockEntry {
        let wallpaper = WidgetDataStore.loadChronoWallpaper()
        let hour = Calendar.current.component(.hour, from: date)
        let phase = wallpaper?.chronoPhases.first(where: { $0.contains(hour: hour) })
        return ChronoClockEntry(
            date: date,
            wallpaper: wallpaper,
            phaseName: phase?.displayName ?? "Now"
        )
    }
}

struct ChronoClockWidgetView: View {
    var entry: ChronoClockEntry

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            if let wallpaper = entry.wallpaper,
               let url = URL(string: wallpaper.displayImageURL(at: entry.date)) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.teal.opacity(0.4)
                    }
                }
            } else {
                LinearGradient(colors: [.indigo, .black], startPoint: .top, endPoint: .bottom)
            }

            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                Text(entry.phaseName)
                    .font(.caption.bold())
            }
            .foregroundColor(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.black.opacity(0.5))
            .clipShape(Capsule())
            .padding(8)
        }
        .widgetURL(URL(string: "wallez://chrono"))
    }
}

struct ChronoClockWidget: Widget {
    let kind = WidgetKind.chronoClock

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ChronoClockProvider()) { entry in
            ChronoClockWidgetView(entry: entry)
                .wallezWidgetBackground()
        }
        .configurationDisplayName("Chrono Clock")
        .description("Shows the current phase of your Chrono wallpaper.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
