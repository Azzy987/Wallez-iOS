import SwiftUI

// MARK: - Chrome stroke (matches CollapsibleInfoContainer border)

enum WallezChromeBorder {
    static let color = Color.white.opacity(0.14)
    static let lineWidth: CGFloat = 1
}

extension View {
    func wallezChromeStroke<S: Shape>(in shape: S) -> some View {
        overlay(shape.stroke(WallezChromeBorder.color, lineWidth: WallezChromeBorder.lineWidth))
    }

    /// Gradient edge + soft depth so wallpaper cards read clearly on dark backgrounds.
    func wallpaperCardChrome(cornerRadius: CGFloat) -> some View {
        modifier(WallpaperCardChromeModifier(cornerRadius: cornerRadius))
    }
}

// MARK: - Wallpaper grid card chrome (gradient border + elevation)

private struct WallpaperCardChromeModifier: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(colorScheme == .dark ? 0.28 : 0.16),
                            Color.white.opacity(colorScheme == .dark ? 0.08 : 0.05),
                            Color.white.opacity(colorScheme == .dark ? 0.14 : 0.08)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: colorScheme == .dark ? 1.25 : 1
                )
            }
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.45 : 0.12),
                radius: colorScheme == .dark ? 16 : 10,
                x: 0,
                y: colorScheme == .dark ? 8 : 5
            )
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.22 : 0.06),
                radius: colorScheme == .dark ? 4 : 3,
                x: 0,
                y: colorScheme == .dark ? 2 : 1
            )
    }
}

// MARK: - Glass icon button (detail / preview chrome)

struct WallezDetailGlassButton: View {
    let systemName: String
    var size: CGFloat = 44
    var iconSize: CGFloat = 17
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .background(
            Color.clear.wallezGlass(in: Circle(), shadow: 10)
                .environment(\.colorScheme, .dark)
        )
        .wallezChromeStroke(in: Circle())
    }
}

// MARK: - Lock / Home segmented control

struct PreviewModeToggle: View {
    @Binding var selection: WallpaperPreviewScreen.PreviewMode
    @Namespace private var pillNamespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(WallpaperPreviewScreen.PreviewMode.allCases, id: \.self) { mode in
                Button {
                    guard selection != mode else { return }
                    withAnimation(.easeOut(duration: 0.22)) {
                        selection = mode
                    }
                } label: {
                    Text(mode.rawValue)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(selection == mode ? Color.black : Color.white.opacity(0.92))
                        .frame(minWidth: 64)
                        .padding(.vertical, 10)
                        .background {
                            if selection == mode {
                                Capsule()
                                    .fill(Color.white.opacity(0.96))
                                    .matchedGeometryEffect(id: "previewModePill", in: pillNamespace)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(
            Color.clear.wallezGlass(in: Capsule(), shadow: 10)
                .environment(\.colorScheme, .dark)
        )
        .wallezChromeStroke(in: Capsule())
    }
}

// MARK: - Color swatches row

struct WallpaperColorSwatches: View {
    let colors: [String]
    var dotSize: CGFloat = 22
    var fullWidth: Bool = false
    var onColorTap: ((String) -> Void)? = nil

    var body: some View {
        if colors.isEmpty {
            EmptyView()
        } else if fullWidth {
            HStack(spacing: fullWidthGutter) {
                ForEach(colors, id: \.self) { token in
                    flexibleSwatch(token: token)
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(colors, id: \.self) { token in
                        swatchButton(token: token, size: dotSize)
                    }
                }
            }
        }
    }

    private var fullWidthGutter: CGFloat { colors.count > 1 ? 14 : 0 }

    @ViewBuilder
    private func flexibleSwatch(token: String) -> some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height, 48)
            swatchButton(token: token, size: max(side, 24))
                .frame(width: side, height: side, alignment: .leading)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    @ViewBuilder
    private func swatchButton(token: String, size: CGFloat) -> some View {
        let circle = Circle()
            .fill(Color(hex: token))
            .frame(width: size, height: size)
            .overlay(Circle().stroke(Color.white.opacity(0.35), lineWidth: 1))

        if let onColorTap {
            Button {
                onColorTap(token.firestoreColorCanonical)
            } label: {
                circle
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Wallpapers in this color")
        } else {
            circle
        }
    }
}

// MARK: - Lock screen clock (iOS-style)

struct LockScreenClockView: View {
    let date: Date
    /// When `true`, clock uses white (for dark wallpapers). When `false`, uses dark text on light wallpapers.
    var useLightForeground: Bool = true

    private var primaryForeground: Color {
        useLightForeground ? .white : Color(white: 0.08)
    }

    private var secondaryForeground: Color {
        useLightForeground ? Color.white.opacity(0.95) : Color(white: 0.08).opacity(0.72)
    }

    private var shadowColor: Color {
        useLightForeground ? Color.black.opacity(0.4) : Color.white.opacity(0.35)
    }

    private var dateLine: String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "EEE MMM d"
        return formatter.string(from: date)
    }

    private var timeLine: String {
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateFormat = "h:mm"
        return formatter.string(from: date)
    }

    var body: some View {
        VStack(spacing: 6) {
            Text(dateLine)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(secondaryForeground)
                .shadow(color: shadowColor, radius: 8, y: 2)

            Text(timeLine)
                .font(.system(size: 108, weight: .bold, design: .rounded))
                .foregroundStyle(primaryForeground)
                .tracking(-3)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .shadow(color: shadowColor, radius: 12, y: 4)
        }
        .multilineTextAlignment(.center)
    }
}

