import SwiftUI
import WidgetKit

extension View {
    @ViewBuilder
    func wallezWidgetBackground() -> some View {
        if #available(iOS 17.0, *) {
            containerBackground(for: .widget) {
                Color.black
            }
        } else {
            background(Color.black)
        }
    }
}
