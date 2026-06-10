import SwiftUI

struct WallOfDayCarousel: View {
    let banners: [Banner]
    @Binding var currentIndex: Int
    var onSelect: (Banner) -> Void

    @Environment(\.appTheme) private var theme
    @State private var autoScrollTimer: Timer?

    var body: some View {
        VStack(spacing: 10) {
            TabView(selection: $currentIndex) {
                ForEach(Array(banners.enumerated()), id: \.offset) { index, banner in
                    wallCard(banner)
                        .tag(index)
                        .onTapGesture { onSelect(banner) }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 200)

            HStack(spacing: 6) {
                ForEach(0..<banners.count, id: \.self) { index in
                    Capsule()
                        .fill(index == currentIndex ? theme.primary : theme.onSurface.opacity(0.25))
                        .frame(width: index == currentIndex ? 18 : 6, height: 6)
                        .animation(WallezAnimation.tabSpring, value: currentIndex)
                }
            }
        }
        .onAppear { startAutoScroll() }
        .onDisappear { stopAutoScroll() }
    }

    private func wallCard(_ banner: Banner) -> some View {
        ZStack(alignment: .bottomLeading) {
            CachedAsyncImage(url: URL(string: banner.imageUrl)) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    Rectangle().fill(theme.surfaceVariant)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            VStack(alignment: .leading, spacing: 4) {
                Text("Wall of the Day")
                    .font(.caption.weight(.semibold))
                    .foregroundColor(.white.opacity(0.9))
                Text(banner.name)
                    .font(.headline.bold())
                    .foregroundColor(.white)
                    .lineLimit(1)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .padding(.horizontal)
    }

    private func startAutoScroll() {
        guard banners.count > 1 else { return }
        autoScrollTimer?.invalidate()
        autoScrollTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
            withAnimation(WallezAnimation.tabSpring) {
                currentIndex = (currentIndex + 1) % banners.count
            }
        }
    }

    private func stopAutoScroll() {
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
    }
}
