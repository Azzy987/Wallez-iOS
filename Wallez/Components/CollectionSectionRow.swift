import SwiftUI

struct CollectionSectionRow: View {
    let title: String
    let categories: [Category]
    var isPremium: Bool = false
    var onViewAll: () -> Void
    var onSelect: (Category) -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.title3.bold())
                    .foregroundColor(theme.onSurface)

                Spacer()

                if !categories.isEmpty {
                    Button(action: onViewAll) {
                        Text("View all")
                            .font(.subheadline.weight(.semibold))
                            .foregroundColor(theme.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)

            if categories.isEmpty {
                Text("No collections yet")
                    .font(.subheadline)
                    .foregroundColor(theme.onSurfaceVariant)
                    .padding(.horizontal, 16)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(categories) { category in
                            Button {
                                onSelect(category)
                            } label: {
                                CollectionThumbnailCard(
                                    category: category,
                                    isPremium: isPremium
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }
}

struct CollectionThumbnailCard: View {
    let category: Category
    var isPremium: Bool = false

    @Environment(\.appTheme) private var theme

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: URL(string: category.thumbnail)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    theme.surfaceVariant
                }
            }
            .frame(width: 120, height: 160)
            .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.8)],
                startPoint: .center,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 2) {
                Text(category.name)
                    .font(.caption.bold())
                    .foregroundColor(.white)
                    .lineLimit(2)
                if category.wallpaperCount > 0 {
                    Text("\(category.wallpaperCount) wallpapers")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.75))
                }
            }
            .padding(8)
        }
        .frame(width: 120, height: 160)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if ProAccessManager.shouldShowLock(for: category, isPremium: isPremium) {
                Image(systemName: "lock.fill")
                    .font(.caption2)
                    .foregroundColor(.white)
                    .padding(6)
                    .background(Circle().fill(.black.opacity(0.45)))
                    .padding(6)
            } else if category.isPro {
                ProCollectionBadge(compact: true)
                    .padding(6)
            }
        }
    }
}
