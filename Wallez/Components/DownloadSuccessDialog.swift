import SwiftUI

/// Animated checkmark that pops in and draws its tick on appear.
struct AnimatedCheckmark: View {
    var size: CGFloat = 72
    var color: Color = Color(hex: "AAB4FF")

    @State private var ringScale: CGFloat = 0.4
    @State private var ringOpacity: Double = 0
    @State private var tickProgress: CGFloat = 0
    @State private var pulse: CGFloat = 0.8
    @State private var pulseOpacity: Double = 0.6

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.5), lineWidth: 2)
                .scaleEffect(pulse)
                .opacity(pulseOpacity)

            Circle()
                .fill(color.opacity(0.16))
                .overlay(Circle().stroke(color, lineWidth: 3))
                .scaleEffect(ringScale)
                .opacity(ringOpacity)

            CheckmarkShape()
                .trim(from: 0, to: tickProgress)
                .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                .frame(width: size * 0.5, height: size * 0.5)
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) {
                ringScale = 1.0
                ringOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.35).delay(0.18)) {
                tickProgress = 1.0
            }
            withAnimation(.easeOut(duration: 0.7).delay(0.1)) {
                pulse = 1.6
                pulseOpacity = 0
            }
        }
    }
}

private struct CheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY + rect.height * 0.05))
        p.addLine(to: CGPoint(x: rect.minX + rect.width * 0.38, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return p
    }
}

struct DownloadSuccessDialog: View {
    @Environment(\.appTheme) private var theme
    @Binding var isPresented: Bool
    let wallpaperName: String
    var onDismiss: (() -> Void)? = nil

    @State private var cardScale: CGFloat = 0.85
    @State private var cardOpacity: Double = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture { close() }

            VStack(spacing: 18) {
                AnimatedCheckmark()
                    .padding(.top, 4)

                Text("Download Complete")
                    .font(.poppins(20, weight: .bold))
                    .foregroundColor(theme.onSurface)

                Text("\(wallpaperName) has been saved to your photos")
                    .font(.poppins(14, weight: .regular))
                    .foregroundColor(theme.onSurfaceVariant)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                VStack(spacing: 12) {
                    Button {
                        ToastManager.openPhotosApp()
                        close()
                    } label: {
                        Text("View in Photos")
                            .font(.poppins(16, weight: .semibold))
                            .foregroundColor(theme.onPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Capsule().fill(theme.primary))
                    }
                    .buttonStyle(.plain)

                    Button {
                        close()
                    } label: {
                        Text("Close")
                            .font(.poppins(16, weight: .semibold))
                            .foregroundColor(theme.onSurface)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .glassPill(shape: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 6)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(theme.surface)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.35), radius: 30, y: 12)
            }
            .padding(.horizontal, 40)
            .scaleEffect(cardScale)
            .opacity(cardOpacity)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) {
                cardScale = 1.0
                cardOpacity = 1.0
            }
        }
    }

    private func close() {
        withAnimation(.easeIn(duration: 0.2)) {
            cardScale = 0.9
            cardOpacity = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            isPresented = false
            onDismiss?()
        }
    }
}
