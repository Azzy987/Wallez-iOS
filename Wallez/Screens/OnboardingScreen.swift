import SwiftUI

struct OnboardingScreen: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var firebaseManager: FirebaseManager
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    @State private var currentPage = 0

    let onComplete: () -> Void

    private let pages: [OnboardingPageData] = [
        OnboardingPageData(
            title: "Stunning Wallpapers in 4K",
            subtitle: "Discover high-quality wallpapers crafted to fit your screen perfectly.",
            systemImage: "sparkles",
            cta: "Next"
        ),
        OnboardingPageData(
            title: "Animate Every Mood",
            subtitle: "Choose a style, tweak the vibe, and preview instantly.",
            systemImage: "wand.and.stars",
            cta: "Next"
        ),
        OnboardingPageData(
            title: "Save What You Love",
            subtitle: "Favorite wallpapers, browse by color, and set the perfect look in seconds.",
            systemImage: "heart.fill",
            cta: "Get Started"
        )
    ]

    var body: some View {
        ZStack {
            WallezBackgroundView()

            ScrollingWallpaperWall(urls: firebaseManager.paywallBanners)
                .id(firebaseManager.paywallBanners.joined(separator: "|"))
                .ignoresSafeArea()

            (colorScheme == .dark ? Color.black.opacity(0.38) : Color.white.opacity(0.22))
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                Spacer()
                infoCard
                    .padding(.horizontal, 20)
                bottomControls
                    .padding(.horizontal, 24)
                    .padding(.top, 22)
                    .padding(.bottom, 44)
            }
        }
        .onAppear {
            firebaseManager.loadPaywallBanners()
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack {
            pageIndicator
            Spacer()
            Button("Skip", action: completeOnboarding)
                .font(.subheadline.weight(.semibold))
                .foregroundColor(onboardingChrome)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Color.clear.wallezGlass(in: Capsule(), shadow: 6)
                        .environment(\.colorScheme, colorScheme)
                )
        }
        .padding(.horizontal, 22)
        .padding(.top, 8)
    }

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<pages.count, id: \.self) { index in
                Capsule()
                    .fill(index == currentPage ? WallezBrand.accentColor : onboardingChrome.opacity(0.35))
                    .frame(width: index == currentPage ? 26 : 8, height: 8)
                    .animation(WallezAnimation.pillSpring, value: currentPage)
            }
        }
    }

    private var onboardingChrome: Color {
        colorScheme == .dark ? .white : theme.onSurface
    }

    private var cardTitleColor: Color {
        colorScheme == .dark ? .white : theme.onSurface
    }

    private var cardSubtitleColor: Color {
        colorScheme == .dark ? .white.opacity(0.78) : theme.onSurfaceVariant
    }

    // MARK: - Glass info card

    private var infoCard: some View {
        VStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .frame(width: 56, height: 56)

                onboardingSymbol
            }
            .frame(width: 56, height: 56)

            ZStack(alignment: .top) {
                VStack(alignment: .center, spacing: 8) {
                    Text(page.title)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(cardTitleColor)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(page.subtitle)
                        .font(.system(size: 15, weight: .regular))
                        .foregroundColor(cardSubtitleColor)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .id(currentPage)
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .scale(scale: 0.98)),
                    removal: .opacity.combined(with: .scale(scale: 1.015))
                ))
            }
            .frame(maxWidth: .infinity, minHeight: 112, alignment: .top)
            .clipped()
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .padding(22)
        .background(
            Color.clear.wallezGlass(in: RoundedRectangle(cornerRadius: 36, style: .continuous), shadow: 22)
                .environment(\.colorScheme, colorScheme)
        )
        .animation(.easeInOut(duration: 0.4), value: currentPage)
    }

    @ViewBuilder
    private var onboardingSymbol: some View {
        if #available(iOS 26.0, *) {
            Image(systemName: page.systemImage)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(WallezBrand.accentColor)
                .id(currentPage)
                .transition(.symbolEffect(.drawOn.individually))
        } else {
            Image(systemName: page.systemImage)
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(WallezBrand.accentColor)
                .id(currentPage)
                .transition(.opacity.combined(with: .scale(scale: 0.82)))
        }
    }

    // MARK: - Bottom controls

    private var bottomControls: some View {
        VStack(spacing: 22) {
            Button(action: advanceOrComplete) {
                Text(page.cta)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(WallezBrand.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(
                        Capsule().fill(WallezBrand.accentColor)
                    )
                    .overlay(
                        Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1)
                    )
                    .shadow(color: WallezBrand.accentColor.opacity(0.28), radius: 12, y: 5)
                    .contentTransition(.opacity)
                    .animation(.easeInOut(duration: 0.25), value: currentPage)
            }
            .buttonStyle(.plain)
        }
    }

    private var page: OnboardingPageData { pages[min(currentPage, pages.count - 1)] }

    // MARK: - Actions

    private func advanceOrComplete() {
        if currentPage < pages.count - 1 {
            withAnimation(.easeInOut(duration: 0.4)) { currentPage += 1 }
        } else {
            completeOnboarding()
        }
    }

    private func completeOnboarding() {
        hasCompletedOnboarding = true
        onComplete()
    }

}

private struct OnboardingPageData {
    let title: String
    let subtitle: String
    let systemImage: String
    let cta: String
}

#Preview {
    OnboardingScreen(onComplete: {})
        .environmentObject(ThemeManager.shared)
        .environmentObject(FirebaseManager.shared)
}
