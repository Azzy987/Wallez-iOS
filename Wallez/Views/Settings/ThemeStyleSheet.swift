import SwiftUI

/// "Choose a Style" bottom sheet with a sun <-> moon morph animation that
/// also drives the app theme (Default / Light / Dark).
struct ThemeStyleSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @StateObject private var themeManager = ThemeManager.shared
    @Namespace private var segNamespace

    private let morph = Animation.spring(response: 0.6, dampingFraction: 0.72)

    var body: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(theme.onSurfaceVariant.opacity(0.35))
                .frame(width: 38, height: 5)
                .padding(.top, 12)
                .padding(.bottom, 28)

            ThemeMorphIcon(mode: themeManager.themeMode)
                .frame(height: 180)
                .padding(.bottom, 24)

            Text("Choose a Style")
                .font(.poppins(24, weight: .bold))
                .foregroundColor(theme.onSurface)
                .padding(.bottom, 8)

            Text("Pop or subtle, day or night.\nCustomize your interface.")
                .font(.poppins(15, weight: .regular))
                .foregroundColor(theme.onSurfaceVariant)
                .multilineTextAlignment(.center)
                .padding(.bottom, 28)

            segmentedControl
                .padding(.horizontal, 24)

            accentSection
                .padding(.top, 26)

            Button {
                dismiss()
            } label: {
                Text("Done")
                    .font(.poppins(17, weight: .semibold))
                    .foregroundColor(WallezBrand.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Capsule().fill(WallezBrand.accentColor))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 24)
            .padding(.top, 22)
            .padding(.bottom, 8)

            Spacer(minLength: 12)
        }
        .frame(maxWidth: .infinity)
        .background(theme.surface.ignoresSafeArea())
        .modifier(ThemeSheetDetentModifier())
    }

    // MARK: Accent picker

    private var accentSection: some View {
        VStack(spacing: 14) {
            HStack {
                Text("Accent color")
                    .font(.poppins(15, weight: .semibold))
                    .foregroundColor(theme.onSurface)
                Spacer()
                Text(themeManager.accent.displayName)
                    .font(.poppins(13, weight: .medium))
                    .foregroundColor(theme.onSurfaceVariant)
            }

            HStack(spacing: 0) {
                ForEach(WallezAccent.allCases) { preset in
                    accentSwatch(preset)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.horizontal, 24)
    }

    private func accentSwatch(_ preset: WallezAccent) -> some View {
        let isSelected = themeManager.accent == preset
        return Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                themeManager.accent = preset
            }
        } label: {
            Circle()
                .fill(preset.stops[1])
                .frame(width: 38, height: 38)
                .overlay(
                    Circle()
                        .stroke(theme.onSurface.opacity(isSelected ? 0.9 : 0), lineWidth: 2)
                        .padding(-4)
                )
                .overlay(
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(WallezBrand.onAccent)
                        .opacity(isSelected ? 1 : 0)
                )
                .shadow(color: preset.stops[1].opacity(isSelected ? 0.5 : 0), radius: 8, y: 3)
        }
        .buttonStyle(.plain)
    }

    private var segmentedControl: some View {
        HStack(spacing: 0) {
            segment(.system, label: "System")
            segment(.light, label: "Light")
            segment(.dark, label: "Dark")
        }
        .padding(5)
        .background(
            Capsule().fill(theme.onSurface.opacity(0.08))
        )
        .overlay(
            Capsule().stroke(theme.onSurface.opacity(0.06), lineWidth: 1)
        )
    }

    private func segment(_ mode: ThemeManager.ThemeMode, label: String) -> some View {
        let isSelected = themeManager.themeMode == mode
        return Button {
            guard themeManager.themeMode != mode else { return }
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            withAnimation(morph) {
                themeManager.themeMode = mode
            }
        } label: {
            Text(label)
                .font(.poppins(15, weight: .medium))
                .foregroundColor(isSelected ? WallezBrand.onAccent : theme.onSurface)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(WallezBrand.accentColor)
                            .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                            .matchedGeometryEffect(id: "themeSeg", in: segNamespace)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isSelected ? "Selected" : "")
    }
}

/// Animated disc that morphs between a full sun (light), a crescent moon
/// (dark) and an in-between gibbous (default/system), using a destination-out
/// occluder to carve the crescent.
struct ThemeMorphIcon: View {
    let mode: ThemeManager.ThemeMode

    private let baseSize: CGFloat = 150

    var body: some View {
        Group {
            if mode == .system {
                systemDisc
            } else {
                morphDisc
            }
        }
        .frame(width: baseSize, height: baseSize)
        .animation(.spring(response: 0.6, dampingFraction: 0.72), value: mode)
    }

    /// Sun (light) ⇄ crescent moon (dark) morph.
    private var morphDisc: some View {
        let cfg = Config.forMode(mode)
        return ZStack {
            Circle()
                .fill(cfg.colors[0])

            Circle()
                .fill(Color.black)
                .offset(x: cfg.occluder * baseSize, y: -cfg.occluder * baseSize * 0.32)
                .blendMode(.destinationOut)
        }
        .compositingGroup()
        .frame(width: baseSize, height: baseSize)
        .scaleEffect(cfg.scale)
        .shadow(color: cfg.glow.opacity(0.5), radius: 28)
    }

    /// "System" = a clear day/night split disc with a sun glow and stars.
    private var systemDisc: some View {
        let size = baseSize * 0.92
        return ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color(hex: "FFC15E"), location: 0.5),
                            .init(color: Color(hex: "F5972A"), location: 0.5001),
                            .init(color: Color(hex: "3A2F6B"), location: 0.5002),
                            .init(color: Color(hex: "2A2350"), location: 1.0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Sun glow (day side)
            Circle()
                .fill(Color.white.opacity(0.45))
                .frame(width: size * 0.28, height: size * 0.28)
                .blur(radius: 8)
                .offset(x: -size * 0.22)

            // Stars (night side)
            ForEach(0..<3, id: \.self) { i in
                let positions: [CGSize] = [
                    CGSize(width: size * 0.20, height: -size * 0.18),
                    CGSize(width: size * 0.30, height: size * 0.10),
                    CGSize(width: size * 0.16, height: size * 0.26)
                ]
                Image(systemName: "sparkle")
                    .font(.system(size: i == 0 ? 14 : 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
                    .offset(positions[i])
            }

            // Center divider sheen
            Capsule()
                .fill(Color.white.opacity(0.12))
                .frame(width: 2, height: size)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(color: Color(hex: "AAB4FF").opacity(0.4), radius: 26)
    }

    private struct Config {
        let colors: [Color]
        let occluder: CGFloat   // fraction of baseSize to offset the carve circle
        let scale: CGFloat
        let glow: Color

        static func forMode(_ mode: ThemeManager.ThemeMode) -> Config {
            switch mode {
            case .light:
                return Config(
                    colors: [Color(hex: "FFC15E"), Color(hex: "F5972A")],
                    occluder: 1.25, // pushed fully off -> solid sun
                    scale: 1.0,
                    glow: Color(hex: "F5972A")
                )
            case .dark:
                return Config(
                    colors: [Color(hex: "B3A6FF"), Color(hex: "7C6CF0")],
                    occluder: 0.46, // carves a crescent moon
                    scale: 0.86,
                    glow: Color(hex: "7C6CF0")
                )
            case .system:
                return Config(
                    colors: [Color(hex: "9BD8FF"), Color(hex: "C3B2FF")],
                    occluder: 0.9, // subtle gibbous -> "auto"
                    scale: 0.93,
                    glow: Color(hex: "AAB4FF")
                )
            }
        }
    }
}

/// Sheet sizing: medium-ish fixed height with a grabber.
struct ThemeSheetDetentModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
                .presentationDetents([.height(640)])
                .presentationDragIndicator(.hidden)
        } else {
            content
        }
    }
}
