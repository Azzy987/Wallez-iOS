import SwiftUI

struct HomeDiscoverSection: View {
    let categories: [Category]
    var onSelect: (Category) -> Void
    var onSeeAll: () -> Void

    @Environment(\.appTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeaderView(title: "Discover", actionTitle: "See all", action: onSeeAll)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(categories.prefix(8)) { category in
                        Button {
                            onSelect(category)
                        } label: {
                            discoverCard(category)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private func discoverCard(_ category: Category) -> some View {
        ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: URL(string: category.thumbnail)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    theme.surfaceVariant
                }
            }
            .frame(width: 140, height: 180)
            .clipped()

            LinearGradient(
                colors: [.clear, .black.opacity(0.75)],
                startPoint: .center,
                endPoint: .bottom
            )

            Text(category.name)
                .font(.caption.bold())
                .foregroundColor(.white)
                .lineLimit(2)
                .padding(10)
        }
        .frame(width: 140, height: 180)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(alignment: .topTrailing) {
            if category.isPro {
                ProCollectionBadge(compact: true)
                    .padding(8)
            }
        }
    }

    @ViewBuilder
    static func sectionHeader(title: String, actionTitle: String, action: @escaping () -> Void) -> some View {
        SectionHeaderView(title: title, actionTitle: actionTitle, action: action)
    }
}

struct SectionHeaderView: View {
    let title: String
    let actionTitle: String
    let action: () -> Void
    @Environment(\.appTheme) private var theme

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundColor(theme.onSurface)
            Spacer()
            Button(action: action) {
                Text(actionTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(theme.primary)
            }
        }
        .padding(.horizontal, 16)
    }
}
