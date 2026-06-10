import SwiftUI
import UIKit
import CoreText

/// Centralized Poppins-based type system for Wallez.
///
/// Poppins ships bundled in `Wallez/Fonts` and is registered via `Info.plist`
/// (`UIAppFonts`). `registerBundledFonts()` is a safety net that also registers
/// the files at runtime in case the bundle registration is unavailable.
enum AppFont {
    enum Weight {
        case regular, medium, semibold, bold

        var poppinsName: String {
            switch self {
            case .regular:  return "Poppins-Regular"
            case .medium:   return "Poppins-Medium"
            case .semibold: return "Poppins-SemiBold"
            case .bold:     return "Poppins-Bold"
            }
        }
    }

    static func poppins(_ size: CGFloat, weight: Weight = .regular) -> Font {
        .custom(weight.poppinsName, size: size)
    }

    // MARK: - Semantic styles (mirror common SwiftUI text styles)

    static var largeTitle: Font { poppins(32, weight: .bold) }
    static var title: Font      { poppins(26, weight: .bold) }
    static var title2: Font     { poppins(22, weight: .semibold) }
    static var title3: Font     { poppins(19, weight: .semibold) }
    static var headline: Font   { poppins(16, weight: .semibold) }
    static var body: Font       { poppins(16, weight: .regular) }
    static var callout: Font    { poppins(15, weight: .regular) }
    static var subheadline: Font { poppins(14, weight: .regular) }
    static var footnote: Font   { poppins(13, weight: .regular) }
    static var caption: Font    { poppins(12, weight: .regular) }
    static var caption2: Font   { poppins(11, weight: .regular) }

    /// Registers the bundled Poppins TTFs at runtime (idempotent).
    static func registerBundledFonts() {
        let names = ["Poppins-Regular", "Poppins-Medium", "Poppins-SemiBold", "Poppins-Bold"]
        for name in names {
            guard UIFont(name: name, size: 12) == nil,
                  let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

/// Backwards-compatible alias for older call sites.
struct AppFonts {
    static func body(_ size: CGFloat = 16) -> Font { AppFont.poppins(size, weight: .regular) }
    static func bodyBold(_ size: CGFloat = 16) -> Font { AppFont.poppins(size, weight: .bold) }
    static func display(_ size: CGFloat = 24) -> Font { AppFont.poppins(size, weight: .bold) }
}

extension Font {
    static func poppins(_ size: CGFloat, weight: AppFont.Weight = .regular) -> Font {
        AppFont.poppins(size, weight: weight)
    }
}
