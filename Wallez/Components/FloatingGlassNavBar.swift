import SwiftUI

enum WallezMainTab: Int, CaseIterable {
    case home = 0
    case collections = 1
    case favorites = 2

    var icon: String {
        switch self {
        case .home: return "house"
        case .collections: return "square.grid.2x2"
        case .favorites: return "heart"
        }
    }
}

struct FloatingGlassNavBar: View {
    @Binding var selectedTab: Int

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var navNamespace

    var body: some View {
        HStack(spacing: 22) {
            ForEach(WallezMainTab.allCases, id: \.rawValue) { tab in
                navItem(tab)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 9)
        .wallezFloatingGlass(cornerRadius: 30)
    }

    private func navItem(_ tab: WallezMainTab) -> some View {
        let isSelected = selectedTab == tab.rawValue

        return Button {
            let transaction = Transaction(animation: WallezAnimation.quickEase)
            withTransaction(transaction) {
                selectedTab = tab.rawValue
            }
            TabBarVisibilityManager.shared.show()
        } label: {
            ZStack {
                if isSelected {
                    Circle()
                        .fill(WallezBrand.accentColor)
                        .matchedGeometryEffect(id: "navSelection", in: navNamespace)
                        .frame(width: 44, height: 44)
                }

                Image(systemName: isSelected ? "\(tab.icon).fill" : tab.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(
                        isSelected
                            ? WallezBrand.onAccent
                            : (colorScheme == .dark ? .white.opacity(0.75) : theme.onSurfaceVariant)
                    )
                    .bounceSymbol(on: isSelected)
            }
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
