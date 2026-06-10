import SwiftUI

/// Neutral gradient base with a soft pastel brand glow, adapting to light/dark.
struct WallezBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme

    private let glowPeach = Color(hex: "FFB7A8")
    private let glowSky = Color(hex: "9BD8FF")

    var body: some View {
        ZStack {
            baseGradient

            // Top-trailing peach glow blob
            RadialGradient(
                colors: [glowPeach.opacity(colorScheme == .dark ? 0.14 : 0.12), .clear],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 440
            )
            .blur(radius: 50)

            // Bottom-leading sky glow blob (softer)
            RadialGradient(
                colors: [glowSky.opacity(colorScheme == .dark ? 0.12 : 0.10), .clear],
                center: .bottomLeading,
                startRadius: 0,
                endRadius: 380
            )
            .blur(radius: 60)
        }
        .ignoresSafeArea()
    }

    private var baseGradient: some View {
        Group {
            if colorScheme == .dark {
                LinearGradient(
                    colors: [
                        Color(hex: "121826"),
                        Color(hex: "0F141C"),
                        Color(hex: "0C1018")
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                LinearGradient(
                    colors: [
                        Color(hex: "F8F9FD"),
                        Color(hex: "EFF1F8"),
                        Color(hex: "F5F6FB")
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
    }
}

// MARK: - Unified glass material

extension View {
    /// THE single frosted-glass background for the whole app. Every glass
    /// surface — nav bar, pills, cards, search field, favorite buttons, drawer —
    /// routes through this so the look stays consistent.
    ///
    /// - Parameters:
    ///   - shape: the clipping shape (Capsule, Circle, RoundedRectangle…).
    ///   - interactive: enables the iOS 26 interactive glass response.
    ///   - shadow: drop shadow strength (0 disables).
    @ViewBuilder
    func wallezGlass<S: Shape>(
        in shape: S,
        interactive: Bool = false,
        shadow: CGFloat = 14
    ) -> some View {
        if #available(iOS 26.0, *) {
            self
                .background(Color.clear)
                .glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
                .shadow(color: .black.opacity(shadow > 0 ? 0.22 : 0),
                        radius: shadow, x: 0, y: shadow * 0.4)
        } else {
            self.background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay(shape.fill(Color.white.opacity(0.05)))
                    .overlay(
                        shape.stroke(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.30),
                                    Color.white.opacity(0.10),
                                    Color.white.opacity(0.04)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                    )
                    .shadow(color: .black.opacity(shadow > 0 ? 0.26 : 0),
                            radius: shadow, x: 0, y: shadow * 0.45)
            }
        }
    }

    /// Frosted glass card for grouped content (settings sections, panels).
    func wallezSettingsCard(cornerRadius: CGFloat = 20) -> some View {
        wallezGlass(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous), shadow: 16)
    }

    /// Floating rounded glass surface (nav bar, hero cards).
    func wallezFloatingGlass(cornerRadius: CGFloat = 28) -> some View {
        wallezGlass(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                    interactive: true, shadow: 18)
    }
}
