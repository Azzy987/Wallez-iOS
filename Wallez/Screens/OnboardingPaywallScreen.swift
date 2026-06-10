import SwiftUI
import RevenueCat

// MARK: - Shared accent color for paywall

let paywallAccent = Color(hex: "AAB4FF")

private enum PaywallPlan: String, CaseIterable, Identifiable {
    case monthly
    case yearly

    var id: String { rawValue }
    var title: String { self == .monthly ? "Monthly" : "Yearly" }
    var productID: String { self == .monthly ? AppConfig.monthlyProductID : AppConfig.yearlyProductID }
    var fallbackPrice: String { self == .monthly ? "$2.99" : "$14.99" }
    var period: String { self == .monthly ? "per month" : "per year" }
    var detail: String { self == .monthly ? "Flexible monthly access" : "Best value for a full year" }
}

// MARK: - OnboardingPaywallScreen
// Shown once after onboarding with an explicit close control.

struct OnboardingPaywallScreen: View {
    let onDone: () -> Void

    @StateObject private var rcManager = RevenueCatManager.shared
    @State private var showPrivacyPolicy = false
    @State private var showTerms = false

    var body: some View {
        PaywallContentView(
            showCloseButton: true,
            onDismiss: {
                UserDefaults.standard.set(true, forKey: "paywall_shown_after_onboarding")
                onDone()
            }
        )
        .sheet(isPresented: $showPrivacyPolicy) { PrivacyPolicySheet() }
        .sheet(isPresented: $showTerms) { TermsOfUseSheet() }
        .task {
            if AppConfig.isRevenueCatEnabled {
                await rcManager.refreshAll()
            }
        }
    }
}

// MARK: - PaywallContentView
// Single source of truth for paywall UI — used by both OnboardingPaywallScreen and PremiumScreen.

struct PaywallContentView: View {
    let showCloseButton: Bool
    let onDismiss: () -> Void

    @StateObject private var rcManager = RevenueCatManager.shared
    @StateObject private var firebaseManager = FirebaseManager.shared
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @State private var isPurchasing = false
    @State private var isRestoring = false
    @State private var purchaseError: String? = nil
    @State private var showPrivacyPolicy = false
    @State private var showTerms = false
    @State private var selectedPlan: PaywallPlan = .yearly

    private let features: [PaywallFeature] = [
        PaywallFeature(icon: "hand.raised.fill",
                       title: "Ad-Free Experience",
                       subtitle: "Browse and download without interruptions."),
        PaywallFeature(icon: "square.grid.3x3.fill",
                       title: "Unlock Every Wallpaper",
                       subtitle: "Full access to the entire premium library."),
        PaywallFeature(icon: "sparkles",
                       title: "Premium Filters & Effects",
                       subtitle: "Exclusive styles and color treatments."),
        PaywallFeature(icon: "clock.arrow.2.circlepath",
                       title: "Chrono Live Wallpapers",
                       subtitle: "Dynamic wallpapers that shift with time.")
    ]

    private var ctaTitle: String {
        isPurchasing ? "Processing…" : "Continue with \(selectedPlan.title)"
    }

    private var usesDarkChrome: Bool { colorScheme == .dark }

    private var textPrimary: Color { usesDarkChrome ? .white : theme.onSurface }
    private var textSecondary: Color {
        usesDarkChrome ? .white.opacity(0.72) : theme.onSurfaceVariant
    }

    private var backgroundURLs: [String] {
        firebaseManager.paywallBanners
    }

    var body: some View {
        ZStack {
            // ── Living wallpaper backdrop ────────────────────────────────
            WallezBackgroundView()
            ScrollingWallpaperWall(urls: backgroundURLs)
                .id(backgroundURLs.joined(separator: "|"))
                .ignoresSafeArea()
                .opacity(1)
            (usesDarkChrome ? Color.black.opacity(0.16) : Color.white.opacity(0.10))
            .ignoresSafeArea()

            // ── Glass sheet ──────────────────────────────────────────────
            VStack {
                Spacer(minLength: 0)
                glassSheet
                    .padding(.horizontal, 14)
                    .padding(.bottom, 10)
            }
            .ignoresSafeArea(.keyboard)
        }
        .sheet(isPresented: $showPrivacyPolicy) { PrivacyPolicySheet() }
        .sheet(isPresented: $showTerms) { TermsOfUseSheet() }
        .overlay(alignment: .bottom) { errorToast }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: purchaseError)
        .task {
            if AppConfig.isRevenueCatEnabled { await rcManager.refreshAll() }
        }
        .onAppear {
            if firebaseManager.paywallBanners.isEmpty {
                firebaseManager.loadPaywallBanners()
            }
        }
    }

    // MARK: Glass sheet

    private var glassSheet: some View {
        VStack(alignment: .leading, spacing: 18) {
            header
            featureList
            planCard
            ctaButton
            footer
        }
        .padding(22)
        .background(
            Color.clear.wallezGlass(
                in: RoundedRectangle(cornerRadius: 34, style: .continuous),
                shadow: 26
            )
            .environment(\.colorScheme, usesDarkChrome ? .dark : .light)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .stroke(
                    usesDarkChrome
                        ? Color.white.opacity(0.12)
                        : theme.onSurface.opacity(0.1),
                    lineWidth: 1
                )
        )
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle().fill(.ultraThinMaterial).frame(width: 48, height: 48)
                Image(systemName: "crown.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(WallezBrand.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Unlock Premium")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundColor(textPrimary)
                Text("Get the full Wallez experience — ad-free, with every wallpaper unlocked.")
                    .font(.system(size: 13))
                    .foregroundColor(textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            if showCloseButton {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(textPrimary)
                        .frame(width: 32, height: 32)
                        .background(Color.clear.wallezGlass(in: Circle(), shadow: 4)
                            .environment(\.colorScheme, usesDarkChrome ? .dark : .light))
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Features

    private var featureList: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(Array(features.enumerated()), id: \.offset) { index, feature in
                PaywallFeatureRow(
                    feature: feature,
                    delay: 0.06 * Double(index),
                    titleColor: textPrimary,
                    subtitleColor: textSecondary
                )
            }
        }
    }

    // MARK: Plan card

    private var planCard: some View {
        VStack(spacing: 10) {
            ForEach(PaywallPlan.allCases) { plan in
                planOption(plan)
            }
        }
    }

    private func planOption(_ plan: PaywallPlan) -> some View {
        let isSelected = selectedPlan == plan
        let product = rcManager.product(productID: plan.productID)
        let standardPrice = product?.localizedPriceString ?? plan.fallbackPrice
        let introPrice = product?.introductoryDiscount?.localizedPriceString
        let showsIntroOffer = plan == .yearly
            && introPrice != nil
            && rcManager.isEligibleForIntroOffer(productID: plan.productID)
        let displayedPrice = showsIntroOffer ? (introPrice ?? standardPrice) : standardPrice
        let detail = showsIntroOffer ? "Introductory yearly offer" : plan.detail
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedPlan = plan
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(isSelected ? WallezBrand.accentColor : textSecondary)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 7) {
                        Text(plan.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(textPrimary)
                        if showsIntroOffer {
                            Text("INTRO OFFER")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundColor(WallezBrand.onAccent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(WallezBrand.accentColor))
                        }
                    }
                    Text(detail)
                        .font(.system(size: 11))
                        .foregroundColor(textSecondary)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(displayedPrice)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(textPrimary)
                    Text(plan.period)
                        .font(.system(size: 10))
                        .foregroundColor(textSecondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(usesDarkChrome ? Color.white.opacity(0.06) : theme.surfaceVariant.opacity(0.65))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? WallezBrand.accentColor : textSecondary.opacity(0.18), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: CTA

    private var ctaButton: some View {
        VStack(spacing: 12) {
            Button(action: continueWithSelectedPlan) {
                ZStack {
                    if isPurchasing {
                        ProgressView().tint(WallezBrand.onAccent)
                    } else {
                        Text(ctaTitle)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(WallezBrand.onAccent)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Capsule().fill(WallezBrand.accentColor))
                .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
                .shadow(color: WallezBrand.accentColor.opacity(0.28), radius: 12, y: 5)
            }
            .buttonStyle(.plain)
            .disabled(isPurchasing)

            Button(action: restorePurchases) {
                HStack(spacing: 6) {
                    if isRestoring {
                        ProgressView().tint(textSecondary).scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    Text("Restore Purchases")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(textSecondary)
            }
            .buttonStyle(.plain)
            .disabled(isRestoring)
        }
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                Text("By continuing you agree to our")
                    .foregroundColor(textSecondary.opacity(0.8))
                Button("Terms") { showTerms = true }
                    .foregroundColor(textPrimary.opacity(0.9))
                Text("·").foregroundColor(textSecondary.opacity(0.6))
                Button("Privacy") { showPrivacyPolicy = true }
                    .foregroundColor(textPrimary.opacity(0.9))
            }
            .font(.system(size: 11))

            if !showCloseButton {
                Button(action: {
                    UserDefaults.standard.set(true, forKey: "paywall_shown_after_onboarding")
                    onDismiss()
                }) {
                    Text("Maybe Later")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(textSecondary)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Error toast

    @ViewBuilder
    private var errorToast: some View {
        if let error = purchaseError {
            Text(error)
                .font(.subheadline)
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.red.opacity(0.92))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 24)
                .padding(.bottom, 120)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .onTapGesture { withAnimation { purchaseError = nil } }
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                        withAnimation { purchaseError = nil }
                    }
                }
        }
    }

    // MARK: Purchase

    private func continueWithSelectedPlan() {
        guard !isPurchasing else { return }
        isPurchasing = true
        purchaseError = nil

        Task {
            do {
                let purchased = try await rcManager.purchase(productID: selectedPlan.productID)
                isPurchasing = false
                if purchased {
                    UserDefaults.standard.set(true, forKey: "paywall_shown_after_onboarding")
                    onDismiss()
                }
            } catch {
                isPurchasing = false
                purchaseError = error.localizedDescription
            }
        }
    }

    private func restorePurchases() {
        guard AppConfig.isRevenueCatEnabled else {
            purchaseError = "Purchases are currently unavailable."
            return
        }
        guard !isRestoring else { return }
        isRestoring = true
        purchaseError = nil
        Task {
            do {
                try await rcManager.restorePurchases()
                isRestoring = false
                if rcManager.isPro {
                    UserDefaults.standard.set(true, forKey: "paywall_shown_after_onboarding")
                    onDismiss()
                }
            } catch {
                isRestoring = false
                purchaseError = "Could not restore purchases. Please try again later."
            }
        }
    }
}

// MARK: - Paywall feature model

struct PaywallFeature {
    let icon: String
    let title: String
    let subtitle: String
}

// MARK: - Shimmer card

struct ShimmerCardView: View {
    let width: CGFloat
    let height: CGFloat
    @State private var offset: CGFloat = 0

    var body: some View {
        let shimmerColors: [Color] = [
            Color.white.opacity(0.05),
            Color.white.opacity(0.15),
            Color.white.opacity(0.05)
        ]
        RoundedRectangle(cornerRadius: 24)
            .fill(Color.gray.opacity(0.25))
            .overlay(
                LinearGradient(
                    colors: shimmerColors,
                    startPoint: UnitPoint(x: offset - 0.4, y: offset - 0.4),
                    endPoint: UnitPoint(x: offset, y: offset)
                )
                .clipShape(RoundedRectangle(cornerRadius: 24))
            )
            .frame(width: width, height: height)
            .onAppear {
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                    offset = 1
                }
            }
    }
}

// MARK: - Paywall feature row

struct PaywallFeatureRow: View {
    let feature: PaywallFeature
    let delay: Double
    var titleColor: Color = .white
    var subtitleColor: Color = .white.opacity(0.66)
    @State private var visible = false

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(.ultraThinMaterial).frame(width: 40, height: 40)
                Image(systemName: feature.icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(WallezBrand.accentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(feature.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(titleColor)
                Text(feature.subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(subtitleColor)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .opacity(visible ? 1 : 0)
        .offset(x: visible ? 0 : -24)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78)) { visible = true }
            }
        }
    }
}

// MARK: - Shape helper

struct PaywallTopRoundedShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius: CGFloat = 24
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + radius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - radius, y: rect.minY))
        path.addArc(center: CGPoint(x: rect.maxX - radius, y: rect.minY + radius),
                    radius: radius, startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + radius))
        path.addArc(center: CGPoint(x: rect.minX + radius, y: rect.minY + radius),
                    radius: radius, startAngle: .degrees(180), endAngle: .degrees(-90), clockwise: false)
        path.closeSubpath()
        return path
    }
}
