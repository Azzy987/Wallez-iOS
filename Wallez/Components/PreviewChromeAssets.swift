import SwiftUI

/// Bundled SVG assets for lock / home wallpaper previews (`Assets.xcassets/Preview`).
enum PreviewChromeAssets {
    static let lockWidget = "preview_lock_widget"

    static let homeIcons: [String] = (0..<16).map { String(format: "preview_home_%02d", $0) }
    static let dockIcons: [String] = (0..<4).map { String(format: "preview_dock_%02d", $0) }

    private static func columnWidth(screenWidth: CGFloat) -> CGFloat {
        let horizontalPadding: CGFloat = 22 * 2
        let columnSpacing: CGFloat = 16 * 3
        return (screenWidth - horizontalPadding - columnSpacing) / 4
    }

    /// Shared icon graphic size for grid + dock (one 10% trim for dock spacing).
    static func iconGraphicSide(screenWidth: CGFloat) -> CGFloat {
        min(columnWidth(screenWidth: screenWidth) * 0.96, 68) * 0.9
    }

    /// Home SVGs include a label — scale frame so the 64pt icon region matches `iconGraphicSide`.
    static func gridItemSize(screenWidth: CGFloat) -> (width: CGFloat, height: CGFloat) {
        let iconSide = iconGraphicSide(screenWidth: screenWidth)
        return (iconSide * 103 / 64, iconSide * 108 / 64)
    }
}

struct PreviewHomeIconCell: View {
    let name: String
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: width, height: height)
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}

struct PreviewDockIconCell: View {
    let name: String
    let side: CGFloat

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: side, height: side)
            .accessibilityHidden(true)
    }
}

struct PreviewLockWidgetImage: View {
    var body: some View {
        Image(PreviewChromeAssets.lockWidget)
            .resizable()
            .scaledToFit()
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }
}
