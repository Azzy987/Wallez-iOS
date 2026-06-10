import ActivityKit
import Foundation

struct WallezActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var title: String
        var subtitle: String
        var thumbnailURL: String
        var wallpaperID: String
        var countdownText: String?
        var phaseName: String?
    }

    var activityType: String
}
