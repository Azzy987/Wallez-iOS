import SwiftUI

/// Liquid-glass bottom sheet offering download options:
/// • Standard HD (1080×1920) — free, interstitial ad after download
/// • Original Quality (full resolution) — rewarded ad, or free for Premium
///
/// Premium users get both with no ads.
struct DownloadOptionsSheet: View {
    @Binding var isPresented: Bool
    let isPremium: Bool
    let isRewardReady: Bool
    let onStandard: () -> Void
    let onOriginal: () -> Void
    let onUnlockPremium: () -> Void

    @State private var appeared = false

    var body: some View {
        ZStack(alignment: .bottom) {
            // Dimmed backdrop
            Color.black.opacity(appeared ? 0.5 : 0)
                .ignoresSafeArea()
                .onTapGesture { dismiss() }

            sheet
                .padding(.horizontal, 14)
                .padding(.bottom, 10)
                .offset(y: appeared ? 0 : 400)
        }
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) { appeared = true }
        }
    }

    private var sheet: some View {
        VStack(spacing: 16) {
            // Grabber
            Capsule()
                .fill(Color.white.opacity(0.25))
                .frame(width: 38, height: 5)
                .padding(.top, 4)

            VStack(spacing: 4) {
                Text("Download Wallpaper")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                Text("Choose a quality to save to your Photos")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(.top, 2)

            VStack(spacing: 12) {
                // Standard HD
                optionRow(
                    icon: "square.and.arrow.down",
                    title: "Standard · Full HD",
                    subtitle: "1080 × 1920",
                    trailing: isPremium ? .premium : .none,
                    accent: false,
                    action: { dismiss(then: onStandard) }
                )

                // Original Quality
                optionRow(
                    icon: "sparkles",
                    title: "Original Quality",
                    subtitle: "Full resolution",
                    trailing: isPremium ? .premium : .reward,
                    accent: true,
                    action: {
                        if isPremium {
                            dismiss(then: onOriginal)
                        } else {
                            dismiss(then: onOriginal)
                        }
                    }
                )
            }

            if !isPremium {
                Button(action: { dismiss(then: onUnlockPremium) }) {
                    HStack(spacing: 6) {
                        Image(systemName: "crown.fill").font(.system(size: 12))
                        Text("Go ad-free with Premium")
                            .font(.system(size: 13, weight: .medium))
                    }
                    .foregroundColor(.white.opacity(0.85))
                    .padding(.top, 2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(
            Color.clear.wallezGlass(in: RoundedRectangle(cornerRadius: 30, style: .continuous), shadow: 24)
                .environment(\.colorScheme, .dark)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
    }

    private enum Trailing {
        case none
        case ad(String)
        case reward
        case premium
    }

    @ViewBuilder
    private func optionRow(
        icon: String,
        title: String,
        subtitle: String,
        trailing: Trailing,
        accent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle().fill(.ultraThinMaterial).frame(width: 44, height: 44)
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(accent ? AnyShapeStyle(WallezBrand.accentGradient) : AnyShapeStyle(Color.white))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.66))
                }

                Spacer(minLength: 8)

                trailingBadge(trailing)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(accent ? AnyShapeStyle(WallezBrand.accentGradient) : AnyShapeStyle(Color.white.opacity(0.1)),
                            lineWidth: accent ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func trailingBadge(_ trailing: Trailing) -> some View {
        switch trailing {
        case .none:
            EmptyView()
        case .ad(let label):
            badge(icon: "play.rectangle.fill", text: label, filled: false)
        case .reward:
            badge(icon: "play.circle.fill", text: "Watch ad", filled: false)
        case .premium:
            badge(icon: "crown.fill", text: "Premium", filled: true)
        }
    }

    @ViewBuilder
    private func badge(icon: String, text: String, filled: Bool) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold))
            Text(text).font(.system(size: 11, weight: .semibold))
        }
        .foregroundColor(filled ? WallezBrand.onAccent : .white.opacity(0.85))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule().fill(filled ? AnyShapeStyle(WallezBrand.accentGradient) : AnyShapeStyle(Color.white.opacity(0.12)))
        )
    }

    private func dismiss(then action: (() -> Void)? = nil) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { appeared = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            isPresented = false
            action?()
        }
    }
}
