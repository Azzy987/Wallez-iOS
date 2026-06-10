import SwiftUI

struct PaginatedWallpaperGrid: View {
    let wallpapers: [Wallpaper]
    let isLoading: Bool
    let hasReachedEnd: Bool
    let onLoadMore: () -> Void
    var cardStyle: WallpaperCardStyle = .editorial

    @Environment(\.appTheme) private var theme
    @EnvironmentObject private var favoritesManager: FavoritesManager

    private let horizontalPadding: CGFloat = 6
    private let interItemSpacing: CGFloat = 8

    var body: some View {
        VStack(spacing: 0) {
            LazyVStack(spacing: 16) {
                ForEach(wallpaperRows, id: \.id) { row in
                    HStack(spacing: interItemSpacing) {
                        ForEach(row.items, id: \.wallpaper.id) { item in
                            WallpaperCard(
                                wallpaper: item.wallpaper,
                                wallpapers: wallpapers,
                                currentIndex: item.originalIndex,
                                style: cardStyle
                            )
                            .wallpaperScrollParallax()
                            .onAppear {
                                if item.originalIndex >= wallpapers.count - 5,
                                   !isLoading,
                                   !hasReachedEnd {
                                    onLoadMore()
                                }
                            }
                        }

                        if row.items.count == 1 {
                            Spacer()
                        }
                    }
                }
            }
            .padding(.horizontal, horizontalPadding)

            if !isLoading && !hasReachedEnd && !wallpapers.isEmpty {
                Color.clear
                    .frame(height: 1)
                    .onAppear { onLoadMore() }
            }

            if isLoading && !wallpapers.isEmpty {
                VStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: theme.primary))
                    Text("Loading more wallpapers...")
                        .font(.caption)
                        .foregroundColor(theme.onSurfaceVariant)
                }
                .padding(.vertical, 16)
            }

            if hasReachedEnd && !wallpapers.isEmpty {
                RoundedRectangle(cornerRadius: 12)
                    .fill(theme.surfaceVariant)
                    .frame(height: 40)
                    .overlay(
                        Text("You've reached the end")
                            .font(.caption)
                            .foregroundColor(theme.onSurfaceVariant)
                    )
                    .padding(.horizontal, horizontalPadding)
                    .padding(.vertical, 16)
            }

            if isLoading && wallpapers.isEmpty {
                VStack(spacing: 16) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: theme.primary))
                        .scaleEffect(1.2)
                    Text("Loading wallpapers...")
                        .font(.subheadline)
                        .foregroundColor(theme.onSurfaceVariant)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            }
        }
    }

    private var wallpaperRows: [WallpaperRow] {
        var rows: [WallpaperRow] = []
        var currentRow: [WallpaperItem] = []

        for (index, wallpaper) in wallpapers.enumerated() {
            currentRow.append(WallpaperItem(wallpaper: wallpaper, originalIndex: index))
            if currentRow.count == 2 || index == wallpapers.count - 1 {
                rows.append(WallpaperRow(items: currentRow))
                currentRow = []
            }
        }

        return rows
    }

    private struct WallpaperItem {
        let wallpaper: Wallpaper
        let originalIndex: Int
    }

    private struct WallpaperRow: Identifiable {
        let items: [WallpaperItem]
        var id: Int { items.first?.originalIndex ?? 0 }
    }
}
