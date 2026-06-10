import SwiftUI

class ThemeManager: ObservableObject {
    static let shared = ThemeManager()
    
    enum ThemeMode: String, CaseIterable {
        case system = "System"
        case light = "Light"
        case dark = "Dark"
    }
    
    @Published var themeMode: ThemeMode {
        didSet {
            UserDefaults.standard.set(themeMode.rawValue, forKey: "themeMode")
            updateTheme()
        }
    }

    /// User-selectable pastel accent preset. Persisted; drives `WallezBrand`.
    @Published var accent: WallezAccent {
        didSet {
            UserDefaults.standard.set(accent.rawValue, forKey: "accentPreset")
        }
    }

    @Published private(set) var theme: AppColorScheme
    private var observer: NSKeyValueObservation?
    
    private init() {
        let storedMode = ThemeMode(
            rawValue: UserDefaults.standard.string(forKey: "themeMode") ?? ThemeMode.system.rawValue
        ) ?? .system
        self.themeMode = storedMode
        self.theme = Self.theme(for: storedMode)
        self.accent = WallezAccent(rawValue: UserDefaults.standard.string(forKey: "accentPreset") ?? "sunset") ?? .sunset
        setupThemeObserver()
    }
    
    private func setupThemeObserver() {
        // System appearance changes are handled by RootView via @Environment(\.colorScheme).
        // This observer handles the case where the app returns to foreground with a
        // changed system appearance while in system mode.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(appDidBecomeActive),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    @objc private func appDidBecomeActive() {
        if themeMode == .system {
            updateTheme()
        }
    }
    
    deinit {
        observer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }
    
    /// Called by RootView whenever SwiftUI's colorScheme environment changes.
    /// This is the authoritative source for system appearance — no trait collection polling needed.
    func applySystemColorScheme(_ colorScheme: ColorScheme) {
        // Only drives the theme while in System mode; explicit modes are fixed.
        guard themeMode == .system else { return }
        let resolved = colorScheme == .dark ? AppColors.dark : AppColors.light
        if theme != resolved { setThemeWithoutAnimation(resolved) }
    }

    func updateTheme() {
        // For explicit light/dark modes we know the theme immediately.
        // For system mode, RootView drives the theme via applySystemColorScheme(_:).
        switch themeMode {
        case .dark:   setThemeWithoutAnimation(AppColors.dark)
        case .light:  setThemeWithoutAnimation(AppColors.light)
        case .system: setThemeWithoutAnimation(Self.currentSystemTheme())
        }
    }

    /// Recolor instantly even when called from inside a `withAnimation` block
    /// (e.g. the theme sheet). Animating every color across the whole view tree
    /// caused a noticeable first-switch hitch while blur materials realized.
    private func setThemeWithoutAnimation(_ newTheme: AppColorScheme) {
        var txn = Transaction()
        txn.disablesAnimations = true
        withTransaction(txn) { theme = newTheme }
    }

    private static func theme(for mode: ThemeMode) -> AppColorScheme {
        switch mode {
        case .dark:   return AppColors.dark
        case .light:  return AppColors.light
        case .system: return currentSystemTheme()
        }
    }

    private static func currentSystemTheme() -> AppColorScheme {
        // A window can be carrying the app's explicit preferredColorScheme.
        // UIScreen remains the reliable source for the device appearance when
        // the user switches from an app override back to System.
        let style = UIScreen.main.traitCollection.userInterfaceStyle
        return style == .dark ? AppColors.dark : AppColors.light
    }
}

// Add these at the top of the file or move to a separate Theme file
struct AppColorScheme: Equatable {
    let themeType: ThemeType
    let primary: Color
    let onPrimary: Color
    let primaryContainer: Color
    let onPrimaryContainer: Color
    let secondary: Color
    let onSecondary: Color
    let secondaryContainer: Color
    let onSecondaryContainer: Color
    let background: Color
    let onBackground: Color
    let surface: Color
    let onSurface: Color
    let surfaceVariant: Color
    let onSurfaceVariant: Color
    
    enum ThemeType {
        case light
        case dark
    }
    
    static func == (lhs: AppColorScheme, rhs: AppColorScheme) -> Bool {
        lhs.themeType == rhs.themeType
    }
}

struct AppColors {
    // Light — soft pastel surfaces with a periwinkle brand accent.
    static let light = AppColorScheme(
        themeType: .light,
        primary: Color(hex: "6D78F5"),
        onPrimary: .white,
        primaryContainer: Color(hex: "E5E8FF"),
        onPrimaryContainer: Color(hex: "2A2F66"),
        secondary: Color(hex: "5B647A"),
        onSecondary: .white,
        secondaryContainer: Color(hex: "E6E9F2"),
        onSecondaryContainer: Color(hex: "1E2433"),
        background: Color(hex: "F6F7FB"),
        onBackground: Color(hex: "121624"),
        surface: Color(hex: "FFFFFF"),
        onSurface: Color(hex: "141925"),
        surfaceVariant: Color(hex: "ECEEF5"),
        onSurfaceVariant: Color(hex: "6B7280")
    )

    // Dark (default) — refined navy-charcoal, lighter and softer than pure
    // black, with a periwinkle accent that pairs with the pastel gradient.
    static let dark = AppColorScheme(
        themeType: .dark,
        primary: Color(hex: "AAB4FF"),
        onPrimary: Color(hex: "121426"),
        primaryContainer: Color(hex: "2A3052"),
        onPrimaryContainer: Color(hex: "DDE2FF"),
        secondary: Color(hex: "A2ACBD"),
        onSecondary: Color(hex: "121624"),
        secondaryContainer: Color(hex: "262E3C"),
        onSecondaryContainer: Color(hex: "E4E8F0"),
        background: Color(hex: "0F141C"),
        onBackground: Color(hex: "F2F5FA"),
        surface: Color(hex: "171D27"),
        onSurface: Color(hex: "F2F5FA"),
        surfaceVariant: Color(hex: "232B38"),
        onSurfaceVariant: Color(hex: "9AA5B4")
    )
}

/// Selectable pastel accent presets (chosen in the Theme dialog / Settings).
enum WallezAccent: String, CaseIterable, Identifiable {
    case aurora   // peach → lilac → sky (default)
    case grape    // lilac → violet → periwinkle
    case ocean    // sky → blue → periwinkle
    case rose     // pink → rose → lilac
    case sunset   // peach → coral → gold
    case mint     // mint → aqua → sky

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .aurora: return "Aurora"
        case .grape:  return "Grape"
        case .ocean:  return "Ocean"
        case .rose:   return "Rose"
        case .sunset: return "Sunset"
        case .mint:   return "Mint"
        }
    }

    var stops: [Color] {
        switch self {
        case .aurora: return [Color(hex: "FFB7A8"), Color(hex: "C3B2FF"), Color(hex: "9BD8FF")]
        case .grape:  return [Color(hex: "C3B2FF"), Color(hex: "A78BFA"), Color(hex: "8AB4FF")]
        case .ocean:  return [Color(hex: "9BD8FF"), Color(hex: "7CC0FF"), Color(hex: "A0ABFF")]
        case .rose:   return [Color(hex: "FFB7C5"), Color(hex: "FFC8DD"), Color(hex: "D9B8FF")]
        case .sunset: return [Color(hex: "FFC07A"), Color(hex: "FF9EB5"), Color(hex: "FFD27A")]
        case .mint:   return [Color(hex: "A8E6CF"), Color(hex: "9BE7D8"), Color(hex: "9BD8FF")]
        }
    }
}

/// Brand visual identity — single source of truth for the pastel accent
/// gradient. The active preset is driven by `ThemeManager` so it can be
/// customized by the user and updates live.
enum WallezBrand {
    static var accent: WallezAccent { ThemeManager.shared.accent }

    static var accentStops: [Color] { accent.stops }

    /// Single pastel accent used for controls and symbols. Keeping this solid
    /// avoids the visual noise and extra compositing of multi-stop gradients.
    static var accentColor: Color { accent.stops[1] }

    static var accentGradient: LinearGradient {
        LinearGradient(colors: [accentColor, accentColor], startPoint: .leading, endPoint: .trailing)
    }

    static var accentGradientDiagonal: LinearGradient {
        LinearGradient(colors: [accentColor, accentColor], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    /// Dark ink that reads cleanly on top of the pastel gradient.
    static let onAccent = Color(hex: "16182A")

    /// Screen titles use solid colors for predictable contrast.
    static func headerTitleStyle(colorScheme: ColorScheme) -> AnyShapeStyle {
        if colorScheme == .dark {
            return AnyShapeStyle(accentColor)
        }
        return AnyShapeStyle(Color(hex: "1A1D2E"))
    }
}

extension View {
  func wallezHeaderTitle(colorScheme: ColorScheme) -> some View {
    foregroundStyle(WallezBrand.headerTitleStyle(colorScheme: colorScheme))
  }
}
