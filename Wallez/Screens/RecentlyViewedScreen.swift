import SwiftUI

struct RecentlyViewedScreen: View {
    var onDismiss: () -> Void

    @ObservedObject private var recentlyViewed = RecentlyViewedManager.shared
    @Environment(\.appTheme) private var theme
    @State private var showClearConfirm = false

    var body: some View {
        ZStack {
            WallezBackgroundView()

            VStack(spacing: 0) {
                header

                if recentlyViewed.wallpapers.isEmpty {
                    emptyState
                } else {
                    ScrollView(showsIndicators: false) {
                        PaginatedWallpaperGrid(
                            wallpapers: recentlyViewed.wallpapers,
                            isLoading: false,
                            hasReachedEnd: true,
                            onLoadMore: {},
                            cardStyle: .editorial
                        )
                        .environmentObject(FavoritesManager.shared)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .alert("Clear History?", isPresented: $showClearConfirm) {
            Button("Cancel", role: .cancel) {}
            Button("Clear All", role: .destructive) {
                recentlyViewed.clearAll()
            }
        } message: {
            Text("This will remove all recently viewed wallpapers.")
        }
    }

    private var header: some View {
        HStack {
            Button(action: onDismiss) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(theme.onSurface)
                    .frame(width: 44, height: 44)
                    .glassPill(shape: Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Text("Recently Viewed")
                .font(.poppins(18, weight: .semibold))
                .foregroundColor(theme.onSurface)

            Spacer()

            Button {
                if !recentlyViewed.wallpapers.isEmpty {
                    showClearConfirm = true
                }
            } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.red)
                    .frame(width: 44, height: 44)
                    .glassPill(shape: Circle())
            }
            .buttonStyle(.plain)
            .opacity(recentlyViewed.wallpapers.isEmpty ? 0.35 : 1)
            .disabled(recentlyViewed.wallpapers.isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "clock")
                .font(.system(size: 52))
                .foregroundColor(theme.onSurfaceVariant)
            Text("No recently viewed wallpapers")
                .font(.poppins(16, weight: .medium))
                .foregroundColor(theme.onSurface)
            Text("Wallpapers you view will appear here")
                .font(.poppins(14, weight: .regular))
                .foregroundColor(theme.onSurfaceVariant)
            Spacer()
        }
    }
}
