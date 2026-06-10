import SwiftUI

/// Presents content with a circular reveal that expands from the search button
/// area (top-trailing) and collapses back into it on close. Falls back to a
/// plain fade when Reduce Motion is enabled.
struct SearchRevealContainer<Content: View>: View {
    @Binding var isPresented: Bool
    let content: (@escaping () -> Void) -> Content

    @State private var revealed = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let animation = Animation.spring(response: 0.5, dampingFraction: 0.82)

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 1)
            let height = max(geo.size.height, 1)
            let origin = CGPoint(
                x: width - 38,
                y: Self.keyWindowTopInset + 28
            )
            let maxRadius = Self.maxRevealRadius(from: origin, in: CGSize(width: width, height: height))
            let diameter = revealed ? maxRadius * 2 : 0

            content(close)
                .opacity(reduceMotion ? (revealed ? 1 : 0) : 1)
                .mask(
                    Circle()
                        .frame(width: max(diameter, 0.001), height: max(diameter, 0.001))
                        .position(origin)
                )
                .ignoresSafeArea()
                .onAppear {
                    open()
                    // Safety net: if animation state is ever dropped by the insertion
                    // render pass, force reveal so we never get stuck on a blank screen.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                        if !revealed { revealed = true }
                    }
                }
        }
        .ignoresSafeArea()
    }

    private func open() {
        // Defer one runloop tick so the false -> true transition is registered
        // as animatable (otherwise it's collapsed into the insertion render pass
        // and the open animation is skipped).
        DispatchQueue.main.async {
            if reduceMotion {
                withAnimation(.easeOut(duration: 0.2)) { revealed = true }
            } else {
                withAnimation(animation) { revealed = true }
            }
        }
    }

    private func close() {
        if reduceMotion {
            withAnimation(.easeIn(duration: 0.2)) { revealed = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { isPresented = false }
        } else {
            withAnimation(animation) { revealed = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { isPresented = false }
        }
    }

    private static func maxRevealRadius(from origin: CGPoint, in size: CGSize) -> CGFloat {
        let corners = [
            CGPoint(x: 0, y: 0),
            CGPoint(x: size.width, y: 0),
            CGPoint(x: 0, y: size.height),
            CGPoint(x: size.width, y: size.height)
        ]
        let farthest = corners.map { hypot($0.x - origin.x, $0.y - origin.y) }.max() ?? size.width
        return farthest + 24
    }

    private static var keyWindowTopInset: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .safeAreaInsets.top ?? 47
    }
}
