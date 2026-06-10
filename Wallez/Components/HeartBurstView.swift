import SwiftUI

/// A small particle burst of hearts that plays when `trigger` toggles.
/// Lightweight (6 tiny views, one short animation) so it stays smooth.
struct HeartBurstView: View {
    var trigger: Bool
    var color: Color = .red

    // Drives the outward fly-out animation.
    @State private var animate = false
    // Particles are only rendered while a burst is playing — otherwise this
    // overlay would show a static cluster of tiny hearts on top of the icon.
    @State private var isBursting = false

    private let count = 6

    var body: some View {
        ZStack {
            if isBursting {
                ForEach(0..<count, id: \.self) { i in
                    let angle = Double(i) / Double(count) * 2 * .pi
                    Image(systemName: "heart.fill")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundColor(color)
                        .scaleEffect(animate ? 0.3 : 1)
                        .opacity(animate ? 0 : 1)
                        .offset(
                            x: animate ? cos(angle) * 24 : 0,
                            y: animate ? sin(angle) * 24 : 0
                        )
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _ in
            isBursting = true
            animate = false
            withAnimation(.easeOut(duration: 0.5)) {
                animate = true
            }
            // Clear the particles once the animation finishes.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                isBursting = false
                animate = false
            }
        }
    }
}

extension View {
    /// Bounces an SF Symbol when `value` changes (iOS 17+), no-op otherwise.
    @ViewBuilder
    func bounceSymbol<V: Equatable>(on value: V) -> some View {
        if #available(iOS 17.0, *) {
            self.symbolEffect(.bounce, value: value)
        } else {
            self
        }
    }
}
