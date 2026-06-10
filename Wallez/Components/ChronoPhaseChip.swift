import SwiftUI

struct ChronoPhaseChip: View {
    let phase: ChronoPhase
    var isSelected: Bool = false

    @Environment(\.appTheme) private var theme

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: phase.iconName)
                .font(.system(size: 10, weight: .semibold))
            Text(phase.displayName)
                .font(.system(size: 11, weight: .semibold))
        }
        .foregroundColor(isSelected ? theme.onPrimary : theme.onSurface)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(isSelected ? theme.primary : theme.surface.opacity(0.85))
        )
        .overlay(
            Capsule()
                .strokeBorder(theme.onSurface.opacity(isSelected ? 0 : 0.12), lineWidth: 1)
        )
    }
}

struct ChronoPhaseStrip: View {
    let phases: [ChronoPhase]
    let selectedPhase: ChronoPhase?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(phases) { phase in
                ChronoPhaseChip(
                    phase: phase,
                    isSelected: phase.id == selectedPhase?.id
                )
            }
        }
    }
}

#if DEBUG
#Preview {
    ChronoPhaseStrip(
        phases: [
            ChronoPhase(phase: "dawn", imageUrl: "", thumbnail: "", startHour: 5, endHour: 8),
            ChronoPhase(phase: "day", imageUrl: "", thumbnail: "", startHour: 8, endHour: 17),
            ChronoPhase(phase: "dusk", imageUrl: "", thumbnail: "", startHour: 17, endHour: 20),
            ChronoPhase(phase: "night", imageUrl: "", thumbnail: "", startHour: 20, endHour: 5)
        ],
        selectedPhase: ChronoPhase(phase: "day", imageUrl: "", thumbnail: "", startHour: 8, endHour: 17)
    )
    .padding()
}
#endif
