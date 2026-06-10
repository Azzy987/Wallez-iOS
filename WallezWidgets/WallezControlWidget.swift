import SwiftUI
import WidgetKit
import AppIntents

@available(iOS 18.0, *)
struct WallezControlWidget: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.droidates.Wallez.control.today") {
            ControlWidgetButton(action: OpenTodaysWallIntent()) {
                Label("Today's Wall", systemImage: "photo.on.rectangle.angled")
            }
        }
        .displayName("Today's Wall")
        .description("Open today's featured wallpaper in Wallez.")
    }
}

@available(iOS 18.0, *)
struct OpenTodaysWallIntent: AppIntent {
    static var title: LocalizedStringResource = "Today's Wall"
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult {
        if let snapshot = WidgetDataStore.loadWallOfDay() {
            WidgetDeepLinkStore.save("wallez://wallpaper/\(snapshot.id)")
        } else {
            WidgetDeepLinkStore.save("wallez://discover")
        }
        return .result()
    }
}
