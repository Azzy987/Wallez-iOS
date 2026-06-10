import SwiftUI

struct HomeTrendingSection: View {
    let wallpapers: [Wallpaper]
    var onSeeAll: () -> Void

    @Environment(\.appTheme) private var theme
    @State private var selectedWallpaper: Wallpaper?
    @State private var showDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderView(title: "Trending Now", actionTitle: "See all", action: onSeeAll)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(wallpapers.prefix(10).enumerated()), id: \.element.id) { index, wallpaper in
                        Button {
                            selectedWallpaper = wallpaper
                            showDetail = true
                        } label: {
                            trendingCard(wallpaper, rank: index + 1)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .fullScreenCover(isPresented: $showDetail) {
            if let wallpaper = selectedWallpaper {
                WallpaperDetailScreen(
                    wallpaper: wallpaper,
                    isPresented: $showDetail,
                    wallpapers: wallpapers,
                    currentIndex: wallpapers.firstIndex(where: { $0.id == wallpaper.id })
                )
            }
        }
    }

    private func trendingCard(_ wallpaper: Wallpaper, rank: Int) -> some View {
        ZStack(alignment: .topLeading) {
            CachedAsyncImage(url: URL(string: wallpaper.thumbnail.isEmpty ? wallpaper.imageUrl : wallpaper.thumbnail)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    theme.surfaceVariant
                }
            }
            .frame(width: 130, height: 200)
            .clipped()

            Text("#\(rank)")
                .font(.caption2.bold())
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.black.opacity(0.45)))
                .padding(8)
        }
        .frame(width: 130, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
