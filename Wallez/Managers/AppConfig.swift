import Foundation

/// Firestore paths and branding constants for the Wallez iOS app.
enum AppConfig {
    static let appDisplayName = "Wallez"
    static let appSubtitle = "Glass Wallpapers"

    // Collections
    static let homeCollection = "Wallez"
    static let trendingCollection = "TrendingWallpapers"
    static let categoriesCollection = "Categories"
    static let paywallCollection = "PaywallWallpapers"
    static let legacyPaywallCollection = "PaywallBanners"

    // Banners: BannersiOS/{auto-id} sorted by sortOrder
    static let bannersCollection = "BannersiOS"

    // Legacy nested path (deprecated)
    static let bannerBrandDocument = "WallezWallpapers"
    static let bannerSubcollection = "WallezBanners"

    // Users: Users/{brandDoc}/{subcollection}/{uid}
    static let userBrandDocument = "WallezWallpapers"
    static let userSubcollection = "WallezIOSUsers"

    // RevenueCat — products must also be attached to the current offering and Wallez Pro entitlement.
    static let isRevenueCatEnabled = true

    static let revenueCatAPIKey = "appl_xoWTdDDrLBuXMFGiscWycBbeFfc"
    static let entitlementID = "Wallez Pro"
    static let monthlyProductID = "wallez_monthly"
    static let yearlyProductID = "wallez_yearly"

    static let appGroupIdentifier = "group.com.droidates.Wallez"

    static var bannerPath: String {
        bannersCollection
    }

    static var userPath: String {
        "Users/\(userBrandDocument)/\(userSubcollection)"
    }
}
