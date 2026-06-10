import SwiftUI

struct EditorialCategoryGrid: View {
    let categories: [Category]
    var heroNamespace: Namespace.ID?
    var isPremium: Bool = false
    var onSelect: (Category) -> Void

    @Environment(\.appTheme) private var theme
    @State private var appeared = false

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 12) {
            ForEach(Array(categories.enumerated()), id: \.element.id) { index, category in
                Button {
                    onSelect(category)
                } label: {
                    CategoryCard(
                        category: category,
                        style: .editorial,
                        heroNamespace: heroNamespace,
                        showLock: ProAccessManager.shouldShowLock(for: category, isPremium: isPremium)
                    )
                }
                .buttonStyle(CategoryCardButtonStyle())
                .wallezStaggeredAppear(index: index, appeared: appeared)
                .wallezScrollTransition()
            }
        }
        .onAppear {
            appeared = true
        }
    }
}

struct HorizontalCategoryRow: View {
    let title: String
    let subtitle: String?
    let categories: [Category]
    var isPremium: Bool = false
    var onSelect: (Category) -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.bold())
                    .foregroundColor(theme.onSurface)
                if let subtitle {
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundColor(theme.onSurfaceVariant)
                }
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(categories) { category in
                        Button {
                            onSelect(category)
                        } label: {
                            CategoryCard(
                                category: category,
                                style: .horizontal,
                                showLock: ProAccessManager.shouldShowLock(for: category, isPremium: isPremium)
                            )
                            .frame(width: 180)
                        }
                        .buttonStyle(CategoryCardButtonStyle())
                    }
                }
                .padding(.horizontal)
            }
        }
    }
}

private struct CategoryCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(WallezAnimation.quickEase, value: configuration.isPressed)
    }
}
