import SwiftUI

/// Collections carousel with glassmorphic cards and progress bar (Allora + peek layout).
struct CollectionHeroCarousel: View {
    let categories: [Category]
    var isPremium: Bool = false
    var onSelect: (Category) -> Void

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @State private var currentIndex = 0

    private let cardCornerRadius: CGFloat = 34
    private let cardWidthRatio: CGFloat = 0.86

    var body: some View {
        GeometryReader { geo in
            let cardWidth = geo.size.width * cardWidthRatio
            let cardHeight = min(geo.size.height * 0.92, geo.size.width * 1.45)
            let sideInset = (geo.size.width - cardWidth) / 2

            VStack(spacing: 28) {
                TabView(selection: $currentIndex) {
                    ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                        Button {
                            onSelect(category)
                        } label: {
                            glassHeroCard(category, width: cardWidth, height: cardHeight)
                        }
                        .buttonStyle(CollectionCardButtonStyle())
                        .tag(index)
                        .padding(.horizontal, sideInset)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: cardHeight + 8)
                .animation(WallezAnimation.pillSpring, value: currentIndex)

                CollectionCarouselProgressBar(
                    progress: carouselProgress,
                    segmentFraction: segmentFraction
                )
                .padding(.horizontal, 48)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private var segmentFraction: CGFloat {
        guard !categories.isEmpty else { return 1 }
        return 1 / CGFloat(max(categories.count, 1))
    }

    private var carouselProgress: CGFloat {
        guard categories.count > 1 else { return 0 }
        return CGFloat(currentIndex) / CGFloat(categories.count - 1)
    }

    private func glassHeroCard(_ category: Category, width: CGFloat, height: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: URL(string: category.thumbnail)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                case .empty:
                    ZStack {
                        alloraFallbackGradient
                        ProgressView().tint(theme.primary)
                    }
                default:
                    alloraFallbackGradient
                }
            }
            .frame(width: width, height: height)
            .clipped()

            LinearGradient(
                colors: [.clear, .clear, .black.opacity(0.35), .black.opacity(0.65)],
                startPoint: .top,
                endPoint: .bottom
            )

            // Glassmorphic info panel
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(category.name)
                        .font(.poppins(24, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .shadow(color: .black.opacity(0.3), radius: 6, y: 2)

                    HStack(spacing: 6) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.system(size: 12, weight: .semibold))
                        Text("\(max(category.wallpaperCount, 1)) wallpapers")
                            .font(.poppins(13, weight: .medium))
                    }
                    .foregroundColor(.white.opacity(0.95))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background {
                        Capsule()
                            .fill(.ultraThinMaterial)
                            .overlay(
                                Capsule().stroke(Color.white.opacity(0.28), lineWidth: 0.8)
                            )
                    }
                }

                Spacer(minLength: 0)

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 0.8))
                    }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(.ultraThinMaterial.opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.35), Color.white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)

            if ProAccessManager.shouldShowLock(for: category, isPremium: isPremium) {
                VStack {
                    HStack {
                        Spacer()
                        Image(systemName: "lock.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(10)
                            .background {
                                Circle()
                                    .fill(.ultraThinMaterial)
                                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 0.8))
                            }
                            .padding(18)
                    }
                    Spacer()
                }
            }
        }
        .frame(width: width, height: height)
        .clipShape(RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .stroke(Color.white.opacity(colorScheme == .dark ? 0.18 : 0.35), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.18), radius: 28, x: 0, y: 16)
    }

    private var alloraFallbackGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "0C2228"), Color(hex: "134E4A")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Glassmorphic track + teal sliding segment.
struct CollectionCarouselProgressBar: View {
    var progress: CGFloat
    var segmentFraction: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    private let trackHeight: CGFloat = 6

    var body: some View {
        GeometryReader { geo in
            let trackWidth = geo.size.width
            let segmentWidth = max(trackWidth * segmentFraction, 28)
            let maxOffset = max(trackWidth - segmentWidth, 0)
            let offset = maxOffset * min(max(progress, 0), 1)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.ultraThinMaterial)
                    .overlay(
                        Capsule().stroke(Color.white.opacity(colorScheme == .dark ? 0.22 : 0.35), lineWidth: 0.8)
                    )
                    .frame(height: trackHeight)

                Capsule()
                    .fill(WallezBrand.accentGradient)
                    .overlay(
                        Capsule().stroke(Color.white.opacity(0.35), lineWidth: 0.5)
                    )
                    .shadow(color: WallezBrand.accentStops[1].opacity(0.45), radius: 6, y: 2)
                    .frame(width: segmentWidth, height: trackHeight)
                    .offset(x: offset)
                    .animation(WallezAnimation.pillSpring, value: progress)
            }
        }
        .frame(height: trackHeight)
        .padding(.vertical, 4)
        .wallezFloatingGlass(cornerRadius: 8)
    }
}

private struct CollectionCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(WallezAnimation.quickEase, value: configuration.isPressed)
    }
}
