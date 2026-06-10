import SwiftUI

enum HomeFeedFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case trending = "Trending"
    case popular = "Popular"

    var id: String { rawValue }

    var sortOption: HomeSortOption? {
        switch self {
        case .all: return nil
        case .trending: return .hottestViews
        case .popular: return .mostLoved
        }
    }
}

enum HomeFeedSelection: Equatable {
    case builtIn(HomeFeedFilter)
    case tag(String)
    case category(Category)

    var label: String {
        switch self {
        case .builtIn(let filter): return filter.rawValue
        case .tag(let name): return name
        case .category(let category): return category.name
        }
    }
}

enum HomeFeedChip: Identifiable, Equatable {
    case builtIn(HomeFeedFilter)
    case tag(String)
    case category(Category)

    var id: String {
        switch self {
        case .builtIn(let filter): return "builtIn-\(filter.rawValue)"
        case .tag(let name): return "tag-\(name)"
        case .category(let category): return "category-\(category.id)"
        }
    }

    var label: String {
        switch self {
        case .builtIn(let filter): return filter.rawValue
        case .tag(let name): return name
        case .category(let category): return category.name
        }
    }

    /// Capitalized first letter for display (e.g. "blue" → "Blue").
    var displayLabel: String {
        label.capitalizedFirstLetter
    }

    var selection: HomeFeedSelection {
        switch self {
        case .builtIn(let filter): return .builtIn(filter)
        case .tag(let name): return .tag(name)
        case .category(let category): return .category(category)
        }
    }
}

struct HomeFeedFilterPills: View {
    @Binding var selection: HomeFeedSelection
    var dynamicChips: [HomeFeedChip]
    var namespace: Namespace.ID

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var themeManager: ThemeManager

    private var allChips: [HomeFeedChip] {
        HomeFeedFilter.allCases.map { .builtIn($0) } + dynamicChips
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(allChips) { chip in
                        chipButton(chip)
                            .id(chip.id)
                    }
                }
                .padding(.horizontal, 16)
            }
            .onChange(of: selection) { newValue in
                // Keep the selected chip comfortably in view (esp. the last ones).
                guard let selectedChip = allChips.first(where: { $0.selection == newValue }) else { return }
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo(selectedChip.id, anchor: .center)
                }
            }
        }
    }

    private func chipButton(_ chip: HomeFeedChip) -> some View {
        let isSelected = selection == chip.selection

        return Button {
            withAnimation(WallezAnimation.pillSpring) {
                selection = chip.selection
            }
        } label: {
            Text(chip.displayLabel)
                .font(.poppins(15, weight: .medium))
                .foregroundColor(isSelected ? WallezBrand.onAccent : theme.onSurface)
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(WallezBrand.accentColor)
                            .matchedGeometryEffect(id: "homeFeedFilter", in: namespace)
                    } else {
                        Capsule()
                            .fill(theme.surfaceVariant.opacity(colorScheme == .dark ? 0.55 : 0.9))
                            .overlay(
                                Capsule()
                                    .stroke(theme.onSurface.opacity(0.08), lineWidth: 1)
                            )
                    }
                }
        }
        .buttonStyle(.plain)
    }
}

extension String {
    /// Uppercases only the first character, leaving the rest unchanged.
    var capitalizedFirstLetter: String {
        guard let first = first else { return self }
        return first.uppercased() + dropFirst()
    }
}

extension View {
    /// Frosted glass capsule/circle — delegates to the app's single glass
    /// material so pills, the search button and similar chrome stay consistent.
    func glassPill<S: Shape>(shape: S) -> some View {
        wallezGlass(in: shape, shadow: 10)
    }
}
