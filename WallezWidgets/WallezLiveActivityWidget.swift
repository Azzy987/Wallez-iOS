import ActivityKit
import WidgetKit
import SwiftUI

@available(iOS 16.1, *)
struct WallezLiveActivityView: View {
    let context: ActivityViewContext<WallezActivityAttributes>

    var body: some View {
        HStack(spacing: 12) {
            if let url = URL(string: context.state.thumbnailURL) {
                AsyncImage(url: url) { phase in
                    if case .success(let image) = phase {
                        image.resizable().aspectRatio(contentMode: .fill)
                    } else {
                        Color.gray.opacity(0.3)
                    }
                }
                .frame(width: 44, height: 44)
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(context.state.subtitle)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text(context.state.title)
                    .font(.caption.bold())
                    .lineLimit(1)
                if let phase = context.state.phaseName, let countdown = context.state.countdownText {
                    Text("\(phase) in \(countdown)")
                        .font(.caption2)
                        .foregroundColor(.teal)
                }
            }

            Spacer()
        }
        .padding(.horizontal, 8)
    }
}

@available(iOS 16.1, *)
struct WallezLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WallezActivityAttributes.self) { context in
            WallezLiveActivityView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.85))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(context.state.phaseName ?? "Wallez")
                        .font(.caption.bold())
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let countdown = context.state.countdownText {
                        Text(countdown)
                            .font(.caption2.monospacedDigit())
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title)
                        .font(.caption)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.subtitle)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            } compactLeading: {
                Image(systemName: context.state.phaseName != nil ? "moon.stars.fill" : "photo.fill")
            } compactTrailing: {
                Text(context.state.countdownText ?? "•")
                    .font(.caption2.monospacedDigit())
            } minimal: {
                Image(systemName: "photo.fill")
            }
        }
    }
}
