import Foundation

/// Centralized Pro access checks for wallpapers and categories.
enum ProAccessManager {
    static func canDownload(wallpaper: Wallpaper, isPremium: Bool) -> Bool {
        !wallpaper.requiresPro || isPremium
    }

    static func canDownload(category: Category, isPremium: Bool) -> Bool {
        !category.isPro || isPremium
    }

    static func shouldShowLock(for wallpaper: Wallpaper, isPremium: Bool) -> Bool {
        wallpaper.requiresPro && !isPremium
    }

    static func shouldShowLock(for category: Category, isPremium: Bool) -> Bool {
        category.isPro && !isPremium
    }
}
