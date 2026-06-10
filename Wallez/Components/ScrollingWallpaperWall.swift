import SwiftUI

/// A diagonal, continuously scrolling grid of wallpaper thumbnails used as a
/// living backdrop (onboarding + paywall). Columns drift at slightly different
/// speeds for depth. Falls back to soft brand-gradient tiles when no image
/// URLs are available yet, so it always looks intentional.
struct ScrollingWallpaperWall: View {
    let urls: [String]
    var fallbackAssets: [String] = Self.defaultFallbackAssets
    var verticalDrift: CGFloat = 0
    var driftDuration: Double = 7

    @Environment(\.appTheme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let columns = 3
    private let spacing: CGFloat = 12
    private static let defaultFallbackAssets = [
        "preview_home_00", "preview_home_01", "preview_home_02",
        "preview_home_03", "preview_home_04", "preview_home_05",
        "preview_home_06", "preview_home_07", "preview_home_08"
    ]

    var body: some View {
        GeometryReader { geo in
            let overscan: CGFloat = 1.45
            let totalWidth = geo.size.width * overscan
            let colWidth = (totalWidth - spacing * CGFloat(columns - 1)) / CGFloat(columns)
            let isActive = scenePhase == .active

            HStack(spacing: spacing) {
                ForEach(0..<columns, id: \.self) { col in
                    WallpaperMarqueeColumn(
                        urls: columnURLs(for: col),
                        fallbackAssets: fallbackAssetNames(for: col),
                        width: colWidth,
                        speed: col == 1 ? 24 : 18,
                        reversed: col == 1,
                        placeholderSeed: col,
                        isActive: isActive,
                        reduceMotion: reduceMotion
                    )
                }
            }
            .frame(width: totalWidth, height: geo.size.height * overscan)
            .rotationEffect(.degrees(-16))
            .offset(y: verticalDriftOffset)
            .frame(width: geo.size.width, height: geo.size.height)
            .compositingGroup()
        }
        .clipped()
    }

    private var verticalDriftOffset: CGFloat {
        guard verticalDrift > 0, !reduceMotion, scenePhase == .active else { return 0 }
        let phase = Date().timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: driftDuration * 2)
        let progress = phase <= driftDuration ? phase / driftDuration : 2 - (phase / driftDuration)
        return -verticalDrift + (verticalDrift * 2 * progress)
    }

    private func columnURLs(for col: Int) -> [String] {
        guard !urls.isEmpty else { return [] }
        var result: [String] = []
        var i = col
        for _ in 0..<4 {
            result.append(urls[i % urls.count])
            i += columns
        }
        return result
    }

    private func fallbackAssetNames(for col: Int) -> [String] {
        guard !fallbackAssets.isEmpty else { return [] }
        var result: [String] = []
        var i = col
        for _ in 0..<4 {
            result.append(fallbackAssets[i % fallbackAssets.count])
            i += columns
        }
        return result
    }
}

private struct WallpaperMarqueeColumn: View {
    let urls: [String]
    let fallbackAssets: [String]
    let width: CGFloat
    let speed: Double // points per second
    let reversed: Bool
    let placeholderSeed: Int
    let isActive: Bool
    let reduceMotion: Bool

    private var tileHeight: CGFloat { width * 1.55 }
    private var spacing: CGFloat { 12 }
    private var tileCount: Int { max(urls.count, fallbackAssets.count, 4) }
    private var oneSetHeight: CGFloat { CGFloat(tileCount) * (tileHeight + spacing) }

    var body: some View {
        Group {
            if isActive && !reduceMotion {
                TimelineView(.periodic(from: .now, by: 1.0 / 30.0)) { context in
                    columnContent
                        .offset(y: marqueeOffset(at: context.date))
                }
            } else {
                columnContent
            }
        }
        .compositingGroup()
    }

    private var columnContent: some View {
        VStack(spacing: spacing) {
            ForEach(0..<(tileCount * 2), id: \.self) { index in
                tile(at: index % tileCount)
            }
        }
    }

    private func marqueeOffset(at date: Date) -> CGFloat {
        guard oneSetHeight > 0, speed > 0 else { return 0 }
        let traveled = CGFloat(date.timeIntervalSinceReferenceDate * speed)
            .truncatingRemainder(dividingBy: oneSetHeight)
        return reversed ? -oneSetHeight + traveled : -traveled
    }

    @ViewBuilder
    private func tile(at index: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
        Group {
            if urls.indices.contains(index), let url = URL(string: urls[index]) {
                CachedAsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        placeholderFill(index)
                    }
                }
            } else if fallbackAssets.indices.contains(index) {
                Image(fallbackAssets[index])
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                placeholderFill(index)
            }
        }
        .frame(width: width, height: tileHeight)
        .clipped()
        .clipShape(shape)
        .overlay(shape.stroke(Color.white.opacity(0.06), lineWidth: 1))
    }

    private func placeholderFill(_ index: Int) -> some View {
        let stops = WallezBrand.accentStops
        let a = stops[(index + placeholderSeed) % stops.count]
        let b = stops[(index + placeholderSeed + 1) % stops.count]
        return LinearGradient(
            colors: [a.opacity(0.5), b.opacity(0.35)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}
