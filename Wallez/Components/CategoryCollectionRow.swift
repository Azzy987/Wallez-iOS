import SwiftUI

/// A single collection section: the category name on top with a "View all"
/// action, and a horizontal row of that category's wallpaper thumbnails.
/// Falls back to a single card using the category thumbnail when no wallpapers
/// are available locally.
struct CategoryCollectionRow: View {
    let category: Category
    let wallpapers: [Wallpaper]
    var isPremium: Bool = false
    var onViewAll: () -> Void
    var onSelectWallpaper: (Wallpaper, [Wallpaper], Int) -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(category.name)
                    .font(.poppins(19, weight: .semibold))
                    .foregroundColor(theme.onSurface)

                if category.isPro {
                    ProCollectionBadge(compact: true)
                }

                Spacer()

                Button(action: onViewAll) {
                    HStack(spacing: 4) {
                        Text("View all")
                            .font(.poppins(13, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(theme.primary)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    if wallpapers.isEmpty {
                        fallbackCard
                    } else {
                        ForEach(Array(wallpapers.enumerated()), id: \.element.id) { index, wallpaper in
                            Button {
                                onSelectWallpaper(wallpaper, wallpapers, index)
                            } label: {
                                thumbnail(for: wallpaper)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func thumbnail(for wallpaper: Wallpaper) -> some View {
        let url = URL(string: wallpaper.thumbnail.isEmpty ? wallpaper.imageUrl : wallpaper.thumbnail)
        return ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    theme.surfaceVariant
                }
            }
            .frame(width: 132, height: 188)
            .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.7)],
                startPoint: .center,
                endPoint: .bottom
            )

            Text(wallpaper.wallpaperName)
                .font(.poppins(12, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)
                .padding(10)
        }
        .frame(width: 132, height: 188)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .overlay(alignment: .topTrailing) {
            if ProAccessManager.shouldShowLock(for: wallpaper, isPremium: isPremium) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(6)
                    .background(Circle().fill(.black.opacity(0.45)))
                    .padding(8)
            }
        }
    }

    private var fallbackCard: some View {
        Button(action: onViewAll) {
            ZStack(alignment: .bottomLeading) {
                CachedAsyncImage(url: URL(string: category.thumbnail)) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        theme.surfaceVariant
                    }
                }
                .frame(width: 132, height: 188)
                .clipped()

                LinearGradient(
                    colors: [.clear, .black.opacity(0.7)],
                    startPoint: .center,
                    endPoint: .bottom
                )

                Text(category.name)
                    .font(.poppins(12, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .padding(10)
            }
            .frame(width: 132, height: 188)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
