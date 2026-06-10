import SwiftUI
import AppTrackingTransparency

/// Shown once (before the paywall) so users can read and accept the Privacy Policy.
/// After accepting, requests ATT permission, then calls onAccept.
struct PrivacyConsentScreen: View {
    let onAccept: () -> Void

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @State private var showFullPolicy = false
    @State private var isAccepting = false

    private let summary = """
    Before you continue, please review how we handle your data.

    • We collect anonymous usage analytics to improve the app.
    • If you sign in, we store your account info securely via Firebase.
    • We use RevenueCat to manage purchases — no card details are stored by us.
    • We never sell your personal data to third parties.

    Tap "Privacy Policy" to read the full policy.
    """

    var body: some View {
        ZStack {
            WallezBackgroundView()

            VStack(spacing: 0) {
                Spacer().frame(height: 42)

                ZStack {
                    Circle()
                        .fill(WallezBrand.accentGradient)
                        .opacity(0.22)
                        .frame(width: 76, height: 76)
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 31, weight: .medium))
                        .foregroundStyle(WallezBrand.accentGradient)
                }

                Spacer().frame(height: 14)

                Text("Privacy & Data")
                    .font(.system(size: 24, weight: .bold))
                    .wallezHeaderTitle(colorScheme: colorScheme)

                Spacer().frame(height: 8)

                Text("We care about your privacy")
                    .font(.system(size: 14))
                    .foregroundColor(theme.onSurfaceVariant)

                Spacer().frame(height: 28)

                Text(summary)
                    .font(.system(size: 15))
                    .foregroundColor(theme.onSurface)
                    .multilineTextAlignment(.leading)
                    .lineSpacing(5)
                    .padding(22)
                    .frame(minHeight: 250)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        Color.clear.wallezGlass(
                            in: RoundedRectangle(cornerRadius: 22, style: .continuous),
                            shadow: 14
                        )
                    )
                    .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .padding(.horizontal, 18)

                Spacer().frame(height: 16)

                Button {
                    showFullPolicy = true
                } label: {
                    Text("Read Full Privacy Policy →")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(WallezBrand.accentGradient)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    guard !isAccepting else { return }
                    isAccepting = true
                    accept()
                } label: {
                    ZStack {
                        Capsule()
                            .fill(WallezBrand.accentGradient)
                        Capsule()
                            .stroke(Color.white.opacity(0.25), lineWidth: 1)
                        Text(isAccepting ? "Please wait…" : "I Understand & Accept")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(WallezBrand.onAccent)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .shadow(color: WallezBrand.accentStops[1].opacity(0.35), radius: 16, y: 6)
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isAccepting)
                .padding(.horizontal, 18)

                Spacer().frame(height: 12)

                Text("By accepting you agree to our Privacy Policy and Terms of Use.")
                    .font(.system(size: 11))
                    .foregroundColor(theme.onSurfaceVariant.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer().frame(height: 24)
            }
        }
        .sheet(isPresented: $showFullPolicy) {
            PrivacyPolicySheet()
                .environment(\.appTheme, theme)
        }
    }

    private func accept() {
        print("👆 [PrivacyConsent] accept() tapped")

        DispatchQueue.global(qos: .utility).async {
            UserDefaults.standard.set(true, forKey: "privacy_policy_accepted")
        }

        if #available(iOS 14, *) {
            DispatchQueue.main.async {
                ATTrackingManager.requestTrackingAuthorization { status in
                    DispatchQueue.main.async {
                        print("📣 ATT status: \(status.rawValue)")
                        AdManager.shared.startAds()
                        onAccept()
                    }
                }
            }
        } else {
            AdManager.shared.startAds()
            onAccept()
        }
    }
}
