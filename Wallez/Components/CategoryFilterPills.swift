import SwiftUI

struct CategoryFilterPills: View {
    @Binding var selection: CategoryFilter
    var namespace: Namespace.ID

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(CategoryFilter.allCases) { filter in
                    filterPill(filter)
                }
            }
            .padding(.horizontal)
        }
    }

    private func filterPill(_ filter: CategoryFilter) -> some View {
        let isSelected = selection == filter

        return Button {
            withAnimation(WallezAnimation.pillSpring) {
                selection = filter
            }
        } label: {
            Text(filter.rawValue)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(
                    isSelected
                        ? (colorScheme == .dark ? Color(hex: "0B1A1F") : .white)
                        : theme.onSurface
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(colorScheme == .dark ? Color.white : theme.primary)
                            .matchedGeometryEffect(id: "categoryFilterPill", in: namespace)
                    } else {
                        Capsule()
                            .fill(colorScheme == .dark ? Color.white.opacity(0.08) : theme.surface.opacity(0.7))
                            .overlay(
                                Capsule()
                                    .strokeBorder(theme.onSurface.opacity(colorScheme == .dark ? 0.18 : 0.12), lineWidth: 1)
                            )
                    }
                }
        }
        .buttonStyle(.plain)
    }
}
