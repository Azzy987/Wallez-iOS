import SwiftUI

struct CategoryCard: View {
    enum Style {
        case list
        case editorial
        case horizontal
    }

    let category: Category
    var style: Style = .list
    var heroNamespace: Namespace.ID? = nil
    var showLock: Bool = false

    @Environment(\.appTheme) private var theme

    private var cardHeight: CGFloat {
        switch style {
        case .list: return 150
        case .editorial: return 220
        case .horizontal: return 200
        }
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            thumbnailLayer
                .frame(height: cardHeight)
                .clipped()

            if showLock {
                ProLockOverlay()
                    .frame(height: cardHeight)
            }

            overlayContent
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 5)
        .shadow(color: Color.black.opacity(0.08), radius: 2, x: 0, y: 1)
        .overlay(alignment: .topTrailing) {
            badgeOverlay
                .padding(10)
        }
    }

    @ViewBuilder
    private var thumbnailLayer: some View {
        let image = CachedAsyncImage(url: URL(string: category.thumbnail)) { phase in
            switch phase {
            case .empty:
                Rectangle()
                    .fill(Color.gray.opacity(0.3))
                    .overlay(
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.8)
                    )
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .transition(.opacity.combined(with: .scale(scale: 1.05)))
            case .failure:
                ZStack {
                    Color.gray.opacity(0.3)
                    Image(systemName: "photo")
                        .foregroundColor(.white)
                        .font(.largeTitle)
                }
            @unknown default:
                EmptyView()
            }
        }

        if let heroNamespace {
            image
                .matchedGeometryEffect(id: "categoryHero-\(category.id)", in: heroNamespace)
        } else {
            image
        }
    }

    @ViewBuilder
    private var badgeOverlay: some View {
        HStack(spacing: 6) {
            if category.isChrono {
                Image(systemName: "clock.fill")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white)
                    .padding(6)
                    .background(Circle().fill(Color.teal.opacity(0.85)))
            }
            if category.isPro || category.displayBadge == "Pro" {
                ProCollectionBadge(compact: style == .horizontal)
            } else if let badge = category.displayBadge, badge != "Pro" {
                Text(badge.uppercased())
                    .font(.system(size: 10, weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(theme.primary.opacity(0.9)))
            }
        }
    }

    private var overlayContent: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(category.name)
                .font(style == .editorial ? .headline.bold() : .subheadline.bold())
                .foregroundColor(.white)
                .lineLimit(2)

            if category.wallpaperCount > 0 {
                Text("\(category.wallpaperCount) wallpapers")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.85))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
}
