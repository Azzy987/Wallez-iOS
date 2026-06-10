import SwiftUI

// MARK: - Backdrops-style design tokens

enum BackdropDesign {
    // Re-themed from purple to the Wallez periwinkle brand accent.
    static let purple = Color(hex: "AAB4FF")
    static let purpleDark = Color(hex: "8A95F0")
    static let purpleLight = Color(hex: "E5E8FF")

    static var heroGradient: LinearGradient {
        LinearGradient(
            colors: [Color(hex: "2A3A6E"), Color(hex: "20294A"), Color(hex: "161C2E")],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }
}

/// Large screen title + premium / search / settings actions (Backdrops Explore & Collections).
struct BackdropScreenHeader: View {
    let title: String
    var onPremium: (() -> Void)? = nil
    var onSearch: (() -> Void)? = nil
    var onSettings: (() -> Void)? = nil

    @Environment(\.appTheme) private var theme
    @EnvironmentObject private var userManager: UserManager

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .font(.system(size: 34, weight: .bold))
                .foregroundColor(theme.onSurface)

            Spacer()

            HStack(spacing: 14) {
                if let onPremium {
                    Button(action: onPremium) {
                        Image(systemName: userManager.isPremium ? "diamond.fill" : "diamond")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(BackdropDesign.purple)
                    }
                    .buttonStyle(.plain)
                }

                if let onSearch {
                    Button(action: onSearch) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(theme.onSurface)
                    }
                    .buttonStyle(.plain)
                }

                if let onSettings {
                    Button(action: onSettings) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(theme.onSurface)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

/// Horizontal category chips — purple fill when selected.
struct ExploreCategoryPills: View {
    let categories: [Category]
    @Binding var selectedCategoryID: String?
    var namespace: Namespace.ID

    @Environment(\.appTheme) private var theme

    private var pillItems: [(id: String?, name: String)] {
        var items: [(String?, String)] = [(nil, "All")]
        items += categories.map { ($0.id, $0.name) }
        return items
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(pillItems.enumerated()), id: \.offset) { _, item in
                    pillButton(id: item.id, name: item.name)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func pillButton(id: String?, name: String) -> some View {
        let isSelected = selectedCategoryID == id

        return Button {
            withAnimation(WallezAnimation.pillSpring) {
                selectedCategoryID = id
            }
        } label: {
            Text(name)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(isSelected ? .white : theme.onSurface)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(BackdropDesign.purple)
                            .matchedGeometryEffect(id: "exploreCategoryPill", in: namespace)
                    } else {
                        Capsule()
                            .fill(theme.surfaceVariant.opacity(0.55))
                    }
                }
        }
        .buttonStyle(.plain)
    }
}

/// 3-tab floating nav: Explore · Collections · Favorites (Backdrops style).
enum BackdropTab: Int, CaseIterable {
    case explore = 0
    case collections = 1
    case favorites = 2

    var icon: String {
        switch self {
        case .explore: return "safari"
        case .collections: return "square.stack.3d.up"
        case .favorites: return "heart"
        }
    }
}

struct BackdropBottomNav: View {
    @Binding var selectedTab: Int
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var navNS

    var body: some View {
        HStack(spacing: 8) {
            ForEach(BackdropTab.allCases, id: \.rawValue) { tab in
                navButton(tab)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .wallezFloatingGlass(cornerRadius: 28)
    }

    private func navButton(_ tab: BackdropTab) -> some View {
        let isSelected = selectedTab == tab.rawValue

        return Button {
            withAnimation(WallezAnimation.pillSpring) {
                selectedTab = tab.rawValue
            }
            TabBarVisibilityManager.shared.show()
        } label: {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(BackdropDesign.purple)
                        .matchedGeometryEffect(id: "backdropNav", in: navNS)
                        .frame(width: 52, height: 44)
                }

                Image(systemName: tab.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(
                        isSelected ? .white : theme.onSurfaceVariant
                    )
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Purple gradient header for collection detail screens.
struct BackdropCollectionDetailHeader: View {
    let category: Category
    var onBack: () -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            BackdropDesign.heroGradient

            CachedAsyncImage(url: URL(string: category.thumbnail)) { phase in
                if case .success(let image) = phase {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(0.35)
                }
            }
            .clipped()

            LinearGradient(
                colors: [.clear, Color.black.opacity(0.5)],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(.white.opacity(0.2)))
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }

                Text(category.name)
                    .font(.system(size: 32, weight: .bold))
                    .foregroundColor(.white)

                Text(categorySubtitle)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(2)

                HStack(spacing: 6) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.caption)
                    Text("\(max(category.wallpaperCount, 1)) wallpapers")
                        .font(.caption.weight(.semibold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Capsule().fill(.white.opacity(0.2)))
            }
            .padding(20)
            .padding(.top, 48)
        }
        .frame(height: 280)
        .clipShape(RoundedRectangle(cornerRadius: 0))
    }

    private var categorySubtitle: String {
        if category.isChrono {
            return "Art that shifts with the hours of your day."
        }
        if category.isPro {
            return "Exclusive wallpapers you'll only find in Wallez."
        }
        return "Curated wallpapers hand-picked for this collection."
    }
}
