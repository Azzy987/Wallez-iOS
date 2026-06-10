import WidgetKit
import SwiftUI
import AppIntents

struct DiscoverCarouselEntry: TimelineEntry {
    let date: Date
    let state: DiscoverCarouselState
}

struct DiscoverCarouselProvider: TimelineProvider {
    private let refreshInterval: TimeInterval = 4 * 60 * 60

    func placeholder(in context: Context) -> DiscoverCarouselEntry {
        DiscoverCarouselEntry(date: Date(), state: .init(wallpapers: [], currentIndex: 0))
    }

    func getSnapshot(in context: Context, completion: @escaping (DiscoverCarouselEntry) -> Void) {
        let state = WidgetDataStore.loadDiscoverCarousel() ?? DiscoverCarouselState(wallpapers: [], currentIndex: 0)
        completion(DiscoverCarouselEntry(date: Date(), state: state))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DiscoverCarouselEntry>) -> Void) {
        let state = WidgetDataStore.loadDiscoverCarousel() ?? DiscoverCarouselState(wallpapers: [], currentIndex: 0)
        let now = Date()
        let entries = (0..<6).map { offset -> DiscoverCarouselEntry in
            var rotatedState = state
            if !rotatedState.wallpapers.isEmpty {
                rotatedState.currentIndex = (state.currentIndex + offset) % rotatedState.wallpapers.count
            }
            return DiscoverCarouselEntry(
                date: now.addingTimeInterval(TimeInterval(offset) * refreshInterval),
                state: rotatedState
            )
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(refreshInterval * 6))))
    }
}

struct DiscoverCarouselWidgetView: View {
    var entry: DiscoverCarouselEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        ZStack {
            wallpaperImage
            if family == .systemMedium || family == .systemLarge {
                controlsOverlay
            } else {
                compactOverlay
            }
        }
        .widgetURL(entry.state.current.flatMap { URL(string: "wallez://wallpaper/\($0.id)") })
    }

    @ViewBuilder
    private var wallpaperImage: some View {
        if let current = entry.state.current,
           let url = URL(string: current.displayImageURL(at: entry.date)) {
            AsyncImage(url: url) { phase in
                if case .success(let image) = phase {
                    image.resizable().aspectRatio(contentMode: .fill)
                } else {
                    Color.gray.opacity(0.3)
                }
            }
        } else {
            VStack(spacing: 8) {
                Image(systemName: "photo.on.rectangle.angled")
                    .font(.title2)
                Text("Open Wallez to browse")
                    .font(.caption)
            }
            .foregroundColor(.white.opacity(0.8))
        }
    }

    private var compactOverlay: some View {
        VStack(alignment: .leading) {
            Spacer()
            Text(entry.state.current?.name ?? "Discover")
                .font(.caption2.weight(.bold))
                .lineLimit(2)
                .foregroundColor(.white)
                .padding(8)
                .background(.black.opacity(0.42))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var controlsOverlay: some View {
        VStack {
            Spacer()
            HStack {
                if #available(iOS 17.0, *) {
                    Button(intent: PreviousWallpaperIntent()) {
                        Image(systemName: "chevron.left.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if let current = entry.state.current {
                    Text(current.name)
                        .font(.caption.bold())
                        .lineLimit(1)
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.45))
                        .clipShape(Capsule())
                }

                Spacer()

                if #available(iOS 17.0, *) {
                    Button(intent: NextWallpaperIntent()) {
                        Image(systemName: "chevron.right.circle.fill")
                            .font(.title2)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .black.opacity(0.35))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
        }
    }
}

struct DiscoverCarouselWidget: Widget {
    let kind = WidgetKind.discoverCarousel

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DiscoverCarouselProvider()) { entry in
            DiscoverCarouselWidgetView(entry: entry)
                .wallezWidgetBackground()
        }
        .configurationDisplayName("Discover")
        .description("Fresh wallpapers rotate every few hours. Tap arrows to browse without opening the app.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}
