import SwiftUI
import FirebaseFirestore

struct CategoryScreen: View {
    let category: Category
    var heroNamespace: Namespace.ID? = nil
    var onDismiss: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @StateObject private var viewModel: CategoryViewModel

    init(category: Category, heroNamespace: Namespace.ID? = nil, onDismiss: (() -> Void)? = nil) {
        self.category = category
        self.heroNamespace = heroNamespace
        self.onDismiss = onDismiss
        self._viewModel = StateObject(wrappedValue: CategoryViewModel(category: category))
    }

    var body: some View {
        GeometryReader { geo in
            let topInset = geo.safeAreaInsets.top

            ZStack(alignment: .top) {
                WallezBackgroundView()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 0) {
                        CategoryGridContent(paginator: viewModel.paginator(for: "All"))
                            .padding(.top, topInset + 54)
                            .padding(.bottom, 110)
                    }
                }

                topBar(topInset: topInset)
            }
        }
        .navigationBarHidden(true)
        .onAppear { viewModel.loadPaginator(for: "All") }
        .onDisappear { TabBarVisibilityManager.shared.resetForTabSwitch() }
        .gesture(
            DragGesture(minimumDistance: 18)
                .onEnded { value in
                    if value.startLocation.x < 24 && value.translation.width > 90 {
                        closeScreen()
                    }
                }
        )
    }

    // MARK: - Toolbar

    private func topBar(topInset: CGFloat) -> some View {
        HStack(spacing: 12) {
            Button(action: closeScreen) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(theme.onSurface)
                    .frame(width: 36, height: 36)
                    .glassPill(shape: Circle())
            }
            .buttonStyle(.plain)

            Text(category.name)
                .font(.poppins(17, weight: .semibold))
                .foregroundColor(theme.onSurface)
                .lineLimit(1)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, topInset + 4)
        .padding(.bottom, 6)
        .background(
            theme.surface
                .opacity(0.96)
                .overlay(
                    Rectangle()
                        .fill(theme.onSurface.opacity(0.06))
                        .frame(height: 0.5),
                    alignment: .bottom
                )
                .ignoresSafeArea(edges: .top)
        )
    }

    private func closeScreen() {
        if let onDismiss {
            withAnimation(WallezAnimation.heroSpring) { onDismiss() }
        } else {
            dismiss()
        }
    }
}

/// Observes a paginator and renders its grid inside a parent scroll view.
private struct CategoryGridContent: View {
    @ObservedObject var paginator: FirestorePaginator
    @Environment(\.appTheme) private var theme

    var body: some View {
        Group {
            if paginator.wallpapers.isEmpty && paginator.isLoading {
                ProgressView()
                    .tint(theme.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
            } else if paginator.wallpapers.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 36))
                        .foregroundColor(theme.onSurfaceVariant)
                    Text("No wallpapers yet")
                        .font(.poppins(14, weight: .regular))
                        .foregroundColor(theme.onSurfaceVariant)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
            } else {
                PaginatedWallpaperGrid(
                    wallpapers: paginator.wallpapers,
                    isLoading: paginator.isLoading,
                    hasReachedEnd: paginator.hasReachedEnd,
                    onLoadMore: { paginator.loadMoreWallpapers() },
                    cardStyle: .editorial
                )
                .environmentObject(FavoritesManager.shared)
            }
        }
    }
}

struct SubcategoryButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.poppins(14, weight: .medium))
                .foregroundColor(isSelected ? (colorScheme == .dark ? Color(hex: "0B1A1F") : .white) : theme.onSurface)
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background {
                    if isSelected {
                        Capsule().fill(colorScheme == .dark ? Color.white : theme.primary)
                    } else {
                        Color.clear.glassPill(shape: Capsule())
                    }
                }
        }
        .buttonStyle(.plain)
    }
}
