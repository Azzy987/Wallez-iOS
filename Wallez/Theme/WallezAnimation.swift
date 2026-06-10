import SwiftUI

/// Centralized animation tokens for Kavsoft-style motion across Wallez.
enum WallezAnimation {
    /// Grid → detail hero (snappy open, slightly softer close).
    static let heroOpenSpring = Animation.spring(response: 0.42, dampingFraction: 0.92, blendDuration: 0.02)
    static let heroCloseSpring = Animation.spring(response: 0.40, dampingFraction: 0.9, blendDuration: 0.02)
    /// Time to keep thumbnail-only layer during matched-geometry handoff.
    static let heroHandoffDuration: TimeInterval = 0.34
    static let heroSpring = heroOpenSpring
    static let tabSpring = Animation.spring(response: 0.4, dampingFraction: 0.7)
    static let pillSpring = Animation.spring(response: 0.35, dampingFraction: 0.82)
    static let cardAppearSpring = Animation.spring(response: 0.5, dampingFraction: 0.85)
    static let heartSpring = Animation.spring(response: 0.3, dampingFraction: 0.5)
    static let quickEase = Animation.easeOut(duration: 0.2)

    static func staggerDelay(for index: Int, step: Double = 0.05, cap: Int = 8) -> Double {
        Double(min(index, cap)) * step
    }
}

extension View {
    /// Staggered appear animation for grid/list items.
    func wallezStaggeredAppear(index: Int, appeared: Bool) -> some View {
        self
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 16)
            .animation(
                WallezAnimation.cardAppearSpring.delay(WallezAnimation.staggerDelay(for: index)),
                value: appeared
            )
    }

    @ViewBuilder
    func wallezScrollTransition() -> some View {
        if #available(iOS 17.0, *) {
            self.scrollTransition { content, phase in
                content
                    .scaleEffect(phase.isIdentity ? 1 : 0.94)
                    .opacity(phase.isIdentity ? 1 : 0.7)
            }
        } else {
            self
        }
    }
}

/// Shared hero namespace holder for category transitions.
final class CategoryHeroCoordinator: ObservableObject {
    static let shared = CategoryHeroCoordinator()

    @Published var selectedCategoryID: String?
    @Published var isTransitioning = false

    private init() {}
}
