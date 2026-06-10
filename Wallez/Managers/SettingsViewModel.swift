import SwiftUI
import UserNotifications
import MessageUI

// MARK: - Report Issue Type

enum ReportIssueType: String, CaseIterable, Identifiable {
    case copyrightViolation = "COPYRIGHT_VIOLATION"
    case inappropriateContent = "INAPPROPRIATE_CONTENT"
    case qualityIssue = "QUALITY_ISSUE"
    case wrongCategory = "WRONG_CATEGORY"
    case other = "OTHER"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .copyrightViolation: return "Copyright Violation"
        case .inappropriateContent: return "Inappropriate Content"
        case .qualityIssue: return "Poor Quality or Resolution"
        case .wrongCategory: return "Wrong Category"
        case .other: return "Other Issue"
        }
    }
}

// MARK: - Settings View Model

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var cacheSize: String = "0 MB"
    @Published var notificationPermissionStatus: UNAuthorizationStatus = .notDetermined
    @Published var selectedRefreshRate: RefreshRate = .auto
    @Published var showingThemeSelection = false
    @Published var showingRefreshRateSelection = false
    @Published var showingPrivacyPolicy = false
    @Published var showingTermsOfUse = false
    @Published var showingAboutLicenses = false
    @Published var showingFeatureRequest = false
    @Published var showingReportIssue = false
    @Published var showingChangelog = false
    @Published var isLoadingCacheSize = false
    @Published var showPremiumRequired = false
    @Published var showPremiumScreen = false
    @Published var isSyncingFavorites = false
    
    enum RefreshRate: String, CaseIterable {
        case auto = "Auto (System)"
        case hz60 = "60Hz"
        case hz90 = "90Hz"
        case hz120 = "120Hz"
        
        var displayName: String { return self.rawValue }
    }
    
    init() {
        loadSettings()
        calculateCacheSize()
        checkNotificationPermissions()
    }
    
    private func loadSettings() {
        if let savedRefreshRate = UserDefaults.standard.string(forKey: "refreshRate") {
            selectedRefreshRate = RefreshRate(rawValue: savedRefreshRate) ?? .auto
        }
    }
    
    private func saveSettings() {
        UserDefaults.standard.set(selectedRefreshRate.rawValue, forKey: "refreshRate")
    }
    
    func updateRefreshRate(_ rate: RefreshRate) {
        selectedRefreshRate = rate
        saveSettings()
        applyRefreshRate(rate)
    }
    
    private func applyRefreshRate(_ rate: RefreshRate) {
        // In a real app, this would configure the display refresh rate
        print("📱 Applied refresh rate: \(rate.displayName)")
    }
    
    func calculateCacheSize() {
        isLoadingCacheSize = true
        
        Task {
            let size = await getCacheSizeInBackground()
            await MainActor.run {
                self.cacheSize = size
                self.isLoadingCacheSize = false
            }
        }
    }
    
    private func getCacheSizeInBackground() async -> String {
        // Calculate actual cache size
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        var totalSize: Int64 = 0
        
        do {
            let contents = try FileManager.default.contentsOfDirectory(
                at: cacheDirectory,
                includingPropertiesForKeys: [.fileSizeKey],
                options: .skipsHiddenFiles
            )
            
            for fileURL in contents {
                if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
                   let fileSize = resourceValues.fileSize {
                    totalSize += Int64(fileSize)
                }
            }
        } catch {
            print("📱 Error calculating cache size: \(error)")
        }
        
        return ByteCountFormatter.string(fromByteCount: totalSize, countStyle: .file)
    }
    
    func clearCache() {
        Task {
            await clearCacheInBackground()
            await MainActor.run {
                self.calculateCacheSize()
            }
        }
    }
    
    private func clearCacheInBackground() async {
        let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        
        do {
            let contents = try FileManager.default.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            for url in contents {
                try FileManager.default.removeItem(at: url)
            }
            print("📱 Cache cleared successfully")
        } catch {
            print("📱 Error clearing cache: \(error)")
        }
    }
    
    func checkNotificationPermissions() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.notificationPermissionStatus = settings.authorizationStatus
            }
        }
    }
    
    func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, error in
            DispatchQueue.main.async {
                if granted {
                    self.notificationPermissionStatus = .authorized
                } else {
                    self.notificationPermissionStatus = .denied
                }
            }
        }
    }
    
    // TODO: Replace APPSTORE_ID_PLACEHOLDER with the real App Store numeric ID once the app is submitted
    private let appStoreID = "APPSTORE_ID_PLACEHOLDER"

    func openAppStoreForRating() {
        let appStoreURL = "https://apps.apple.com/app/id\(appStoreID)?action=write-review"
        if let url = URL(string: appStoreURL) {
            UIApplication.shared.open(url)
        }
    }

    func shareApp() {
        let appStoreURL = "https://apps.apple.com/app/id\(appStoreID)"
        let text = "Check out Wallez — high-quality wallpapers for iPhone and iPad!"

        let activityVC = UIActivityViewController(activityItems: [text, appStoreURL], applicationActivities: nil)

        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {

            if let popover = activityVC.popoverPresentationController {
                popover.sourceView = rootViewController.view
                popover.sourceRect = CGRect(x: rootViewController.view.bounds.midX, y: rootViewController.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }

            rootViewController.present(activityVC, animated: true)
        }
    }

    func openDeveloperPage() {
        let developerURL = "https://droidates.com"
        if let url = URL(string: developerURL) {
            UIApplication.shared.open(url)
        }
    }
    
    func syncFavorites() {
        guard UserManager.shared.isSignedIn else {
            print("📱 User must sign in to sync favorites")
            return
        }
        
        guard UserManager.shared.isPremium else {
            showPremiumRequired = true
            return
        }
        
        Task {
            await syncFavoritesToFirebase()
        }
    }
    
    @MainActor
    private func syncFavoritesToFirebase() async {
        isSyncingFavorites = true
        
        // Get favorite wallpaper IDs
        let favoriteIds = FavoritesManager.shared.favorites.map { $0.id }
        
        // Sync to Firebase
        await FirebaseUserDataManager.shared.updateFavorites(favoriteIds)
        
        // Wait a moment for visual feedback
        try? await Task.sleep(nanoseconds: 1_000_000_000) // 1 second
        
        isSyncingFavorites = false
        print("✅ Favorites synced to Firebase successfully")
    }
    
    func sendFeatureRequest(title: String, description: String) {
        let subject = "Wallez: Feature Request"
        let body = """
        Feature: \(title)
        
        Description: \(description)
        
        Device: \(UIDevice.current.model) - iOS \(UIDevice.current.systemVersion)
        """
        
        sendEmail(subject: subject, body: body)
    }
    
    func reportIssue() {
        showingReportIssue = true
    }

    func sendIssueReport(issueType: ReportIssueType) {
        let subject = "Wallez: \(issueType.displayName)"
        let body = """
        Issue Type: \(issueType.displayName)

        Description:
        (Please provide additional details here)

        ---
        Device: \(UIDevice.current.model)
        iOS: \(UIDevice.current.systemVersion)
        App Version: \(appVersion) (\(buildNumber))
        """
        sendEmail(subject: subject, body: body)
    }
    
    private func sendEmail(subject: String, body: String) {
        let email = "droidates@gmail.com"
        let urlString = "mailto:\(email)?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&body=\(body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
    
    var appVersion: String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown"
    }
    
    var buildNumber: String {
        return Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "Unknown"
    }
    
    var fullVersionString: String {
        return "Version \(appVersion) (\(buildNumber))"
    }
    
    func openSystemNotificationSettings() {
        if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(settingsURL)
        }
    }
    
    // Privacy Policy — opens web URL, text kept as fallback
    var privacyPolicyText: String { "" }

    // Terms of Use — opens web URL, text kept as fallback
    var termsOfUseText: String { "" }

    // About/Licenses content
    var aboutLicensesText: String {
        return """
        About Wallez

        Version \(appVersion) (\(buildNumber))

        A beautiful wallpaper app featuring high-quality wallpapers for iPhone and iPad.

        For credits and open-source license information, visit:
        https://www.droidates.com/p/s26-ultra-wallpapers-licenses-credits.html
        """
    }
    
    // Changelog content
    var changelogText: String {
        return """
        What's New in Version \(appVersion)
        
        🎨 New Features:
        • Improved wallpaper browsing
        • Improved theme support
        • Enhanced settings screen
        
        🐛 Bug Fixes:
        • Fixed banner indicator positioning
        • Improved theme switching
        • Better performance optimizations
        
        💡 Improvements:
        • Updated UI components
        • Better error handling
        • Enhanced user experience
        
        Previous versions:
        
        Version 1.0.0:
        • Initial release
        • High-quality wallpaper collections
        • Trending collections
        • Favorites system
        """
    }
}
