import WidgetKit
import SwiftUI

@main
struct WallezWidgetsBundle: WidgetBundle {
    var body: some Widget {
        WallOfDayWidget()
        DiscoverCarouselWidget()
        ChronoClockWidget()
        FavoritesWidget()
        if #available(iOS 16.1, *) {
            WallezLiveActivityWidget()
        }
        if #available(iOS 18.0, *) {
            WallezControlWidget()
        }
    }
}
