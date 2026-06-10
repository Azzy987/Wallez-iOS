import SwiftUI

struct ChronoPhaseScrubber: View {
    let wallpaper: Wallpaper
    var onPhaseChange: ((ChronoPhase) -> Void)? = nil

    @Environment(\.appTheme) private var theme
    @State private var previewPhase: ChronoPhase?

    private var phases: [ChronoPhase] {
        wallpaper.chronoPhases
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "clock.fill")
                    .foregroundColor(.teal)
                Text("Chrono Preview")
                    .font(.subheadline.bold())
                    .foregroundColor(theme.onSurface)
                Spacer()
                if let boundary = wallpaper.snapshot.nextPhaseBoundary() {
                    Text("Next shift in \(ChronoManager.formattedCountdown(until: boundary))")
                        .font(.caption)
                        .foregroundColor(theme.onSurfaceVariant)
                }
            }

            ChronoPhaseStrip(
                phases: phases,
                selectedPhase: previewPhase ?? wallpaper.currentPhase
            )

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(phases) { phase in
                        Button {
                            withAnimation(WallezAnimation.pillSpring) {
                                previewPhase = phase
                                onPhaseChange?(phase)
                            }
                        } label: {
                            CachedAsyncImage(url: URL(string: phase.thumbnail.isEmpty ? phase.imageUrl : phase.thumbnail)) { imagePhase in
                                switch imagePhase {
                                case .success(let image):
                                    image.resizable().aspectRatio(contentMode: .fill)
                                default:
                                    Color.gray.opacity(0.3)
                                }
                            }
                            .frame(width: 72, height: 128)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(
                                        (previewPhase ?? wallpaper.currentPhase)?.id == phase.id ? theme.primary : Color.clear,
                                        lineWidth: 2
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(14)
        .background(theme.surface.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
