import SwiftUI

extension View {
    /// Subtle, GPU-driven parallax + scale as the view scrolls through the
    /// viewport. Uses iOS 17 `scrollTransition` (cheap, no per-frame state) and
    /// is a no-op on iOS 16 so scrolling stays smooth on every device.
    @ViewBuilder
    func wallpaperScrollParallax() -> some View {
        if #available(iOS 17.0, *) {
            self.scrollTransition(.interactive, axis: .vertical) { content, phase in
                content
                    .scaleEffect(phase.isIdentity ? 1 : 0.93)
                    .opacity(phase.isIdentity ? 1 : 0.7)
                    .offset(y: phase.value * 14)
            }
        } else {
            self
        }
    }
}
