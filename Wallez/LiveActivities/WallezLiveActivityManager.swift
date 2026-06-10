import ActivityKit
import Foundation

@available(iOS 16.2, *)
enum WallezLiveActivityManager {
    @MainActor
    static func startWallOfDay(wallpaper: Wallpaper) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let attributes = WallezActivityAttributes(activityType: "wallOfDay")
        let state = WallezActivityAttributes.ContentState(
            title: wallpaper.wallpaperName,
            subtitle: "Wall of the Day",
            thumbnailURL: wallpaper.thumbnail.isEmpty ? wallpaper.imageUrl : wallpaper.thumbnail,
            wallpaperID: wallpaper.id,
            countdownText: nil,
            phaseName: nil
        )

        let content = ActivityContent(state: state, staleDate: Calendar.current.date(byAdding: .hour, value: 12, to: Date()))

        Task {
            for activity in Activity<WallezActivityAttributes>.activities where activity.attributes.activityType == "wallOfDay" {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            _ = try? Activity.request(attributes: attributes, content: content)
        }

        ChronoManager.syncWallOfDay(with: wallpaper)
    }

    @MainActor
    static func startChronoCountdown(wallpaper: Wallpaper) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled,
              wallpaper.isChrono,
              let boundary = wallpaper.snapshot.nextPhaseBoundary() else { return }

        let phase = wallpaper.currentPhase
        let attributes = WallezActivityAttributes(activityType: "chrono")
        let state = WallezActivityAttributes.ContentState(
            title: wallpaper.wallpaperName,
            subtitle: "Chrono shift",
            thumbnailURL: wallpaper.currentDisplayImageURL,
            wallpaperID: wallpaper.id,
            countdownText: ChronoManager.formattedCountdown(until: boundary),
            phaseName: phase?.displayName
        )

        let content = ActivityContent(state: state, staleDate: boundary)

        Task {
            for activity in Activity<WallezActivityAttributes>.activities where activity.attributes.activityType == "chrono" {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            _ = try? Activity.request(attributes: attributes, content: content)
        }

        ChronoManager.syncChronoWidget(with: wallpaper)
    }

    @MainActor
    static func endAll() {
        Task {
            for activity in Activity<WallezActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
