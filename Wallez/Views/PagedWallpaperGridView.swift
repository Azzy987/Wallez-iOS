import SwiftUI

struct PagedWallpaperGridView: View {
    @ObservedObject var paginator: FirestorePaginator
    /// When true the grid manages its own initial load via onAppear.
    /// Set to false when the parent (e.g. CategoryScreen) controls loading explicitly.
    var autoLoad: Bool = true
    /// Optional label used purely for diagnostic logging — shows which page this grid belongs to.
    var pageLabel: String = "?"
    @StateObject private var scrollToTopNotifier = ScrollToTopNotifier.shared
    @Environment(\.appTheme) private var theme

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView {
                PaginatedWallpaperGrid(
                    wallpapers: paginator.wallpapers,
                    isLoading: paginator.isLoading,
                    hasReachedEnd: paginator.hasReachedEnd,
                    onLoadMore: { paginator.loadMoreWallpapers() }
                )
                .environmentObject(FavoritesManager.shared)
                .id("pagedTop")
                .padding(.top)
                .padding(.bottom, 100) // clear floating tab bar
                .background(
                    ScrollOffsetObserver { offset in
                        TabBarVisibilityManager.shared.updateScrollOffset(offset)
                    }
                )
            }
            .onAppear {
                if autoLoad && paginator.wallpapers.isEmpty && !paginator.isLoading {
                    paginator.loadInitialWallpapers()
                }
            }
            .onChange(of: scrollToTopNotifier.trigger) { _ in
                withAnimation(.easeInOut(duration: 0.4)) {
                    scrollProxy.scrollTo("pagedTop", anchor: .top)
                }
            }
        }
        .background(theme.background)
    }
}
