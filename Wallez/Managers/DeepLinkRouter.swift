import Foundation
import SwiftUI

@MainActor
final class DeepLinkRouter: ObservableObject {
    static let shared = DeepLinkRouter()

    @Published var pendingWallpaperID: String?
    @Published var shouldOpenDiscover = false

    private init() {}

    func consumePendingDeepLink() {
        guard let defaults = UserDefaults(suiteName: AppGroupConfig.suiteName),
              let urlString = defaults.string(forKey: "pendingDeepLink"),
              let url = URL(string: urlString) else { return }
        defaults.removeObject(forKey: "pendingDeepLink")
        _ = handle(url: url)
    }

    @discardableResult
    func handle(url: URL) -> Bool {
        guard url.scheme?.lowercased() == "wallez" else { return false }

        switch url.host?.lowercased() {
        case "discover", "chrono":
            shouldOpenDiscover = true
            TabManager.shared.setActiveTab(1)
            return true
        case "wallpaper":
            let components = url.pathComponents.filter { $0 != "/" }
            if let id = components.first {
                pendingWallpaperID = id
            }
            return true
        default:
            return false
        }
    }
}
