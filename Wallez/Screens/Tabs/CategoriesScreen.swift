import SwiftUI

struct CategoriesScreen: View {
    var onSearch: () -> Void = {}
    var onSettings: () -> Void = {}
    var onPremium: () -> Void = {}
    var onDrawer: () -> Void = {}
    var onRecentlyViewed: () -> Void = {}

    @EnvironmentObject private var firebaseManager: FirebaseManager
    @EnvironmentObject private var userManager: UserManager
    @Environment(\.appTheme) private var theme

    @Namespace private var heroNamespace
    @State private var hasLoaded = false
    @State private var selectedCategory: Category?
    @State private var showCategoryDetail = false

    private var mainCategories: [Category] {
        firebaseManager.categories
            .filter { !$0.isBrand }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    private var isPremium: Bool {
        userManager.isPremium
    }

    var body: some View {
        ZStack {
            ScrollView(showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 20) {
                    WallezAppTopBar(
                        title: "Categories",
                        onDrawer: onDrawer,
                        onRecentlyViewed: onRecentlyViewed,
                        onSearch: onSearch
                    )
                    .padding(.top, 8)

                    if mainCategories.isEmpty {
                        ProgressView()
                            .tint(theme.primary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 80)
                    } else {
                        EditorialCategoryGrid(
                            categories: mainCategories,
                            heroNamespace: heroNamespace,
                            isPremium: isPremium,
                            onSelect: selectCategory
                        )
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.bottom, 120)
                .background(
                    ScrollOffsetObserver { offset in
                        TabBarVisibilityManager.shared.updateScrollOffset(offset)
                    }
                )
            }

            if showCategoryDetail, let category = selectedCategory {
                CategoryScreen(
                    category: category,
                    heroNamespace: heroNamespace,
                    onDismiss: dismissCategoryDetail
                )
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.96)),
                    removal: .opacity
                ))
                .zIndex(2)
            }
        }
        .refreshable {
            await refreshCategoriesData()
        }
        .onAppear {
            if !hasLoaded {
                firebaseManager.fetchCategories()
                if !firebaseManager.isInitialized && firebaseManager.wallpapers.isEmpty {
                    firebaseManager.initialize()
                }
                hasLoaded = true
            }
        }
    }

    private func selectCategory(_ category: Category) {
        withAnimation(WallezAnimation.heroSpring) {
            selectedCategory = category
            showCategoryDetail = true
            CategoryHeroCoordinator.shared.selectedCategoryID = category.id
            CategoryHeroCoordinator.shared.isTransitioning = true
        }
    }

    private func dismissCategoryDetail() {
        withAnimation(WallezAnimation.heroSpring) {
            showCategoryDetail = false
            selectedCategory = nil
            CategoryHeroCoordinator.shared.isTransitioning = false
            CategoryHeroCoordinator.shared.selectedCategoryID = nil
        }
    }

    @MainActor
    private func refreshCategoriesData() async {
        firebaseManager.fetchCategories()
        try? await Task.sleep(nanoseconds: 500_000_000)
    }
}
