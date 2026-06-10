import SwiftUI

struct PremiumSection: View {
    @StateObject private var userManager = UserManager.shared
    @Environment(\.appTheme) private var theme
    
    var body: some View {
        VStack(spacing: 16) {
            SettingsSectionHeader(title: "Premium")
            
            if userManager.isPremium {
                PremiumActiveCard()
            } else {
                UpgradeToPremiumCard()
            }
        }
    }
}

struct PremiumActiveCard: View {
    @StateObject private var userManager = UserManager.shared
    @Environment(\.appTheme) private var theme
    @State private var showPremiumDetails = false
    
    var body: some View {
        Button(action: {
            showPremiumDetails = true
        }) {
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    // Premium Icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(theme.primaryContainer)
                            .frame(width: 48, height: 48)
                        
                        Image(systemName: "crown.fill")
                            .foregroundColor(theme.primary)
                            .font(.system(size: 20, weight: .bold))
                    }
                    
                    // Premium Info
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("Premium Subscription")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(theme.onSurface)
                            
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                                .font(.system(size: 16))
                        }
                        
                        Text(userManager.premiumStatusText)
                            .font(.system(size: 14))
                            .foregroundColor(theme.onSurfaceVariant)
                        
                        // Premium validity
                        premiumValidityText
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .foregroundColor(theme.onSurfaceVariant)
                        .font(.system(size: 12, weight: .medium))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .wallezSettingsCard()
        }
        .buttonStyle(PlainButtonStyle())
        .sheet(isPresented: $showPremiumDetails) {
            PremiumDetailsSheet()
        }
    }
    
    @ViewBuilder
    private var premiumValidityText: some View {
        if let expiryDate = userManager.premiumExpiryDate {
            Text("Valid until \(formatDate(expiryDate))")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.orange)
        } else {
            Text("Subscription active")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.green)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: date)
    }
}

struct UpgradeToPremiumCard: View {
    @Environment(\.appTheme) private var theme
    @StateObject private var userManager = UserManager.shared
    @State private var showPremiumScreen = false
    @State private var showRewardOffers = false
    
    var body: some View {
        Button(action: {
            showPremiumScreen = true
        }) {
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    // Premium Icon
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(theme.primaryContainer)
                            .frame(width: 48, height: 48)
                        
                        Image(systemName: "star.fill")
                            .foregroundColor(theme.primary)
                            .font(.system(size: 20, weight: .bold))
                    }
                    
                    // Premium Info
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Upgrade to Premium")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(theme.onSurface)
                        
                        Text("Unlock all exclusive wallpapers and features")
                            .font(.system(size: 14))
                            .foregroundColor(theme.onSurfaceVariant)
                            .multilineTextAlignment(.leading)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .foregroundColor(theme.onSurfaceVariant)
                        .font(.system(size: 12, weight: .medium))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .wallezSettingsCard()
        }
        .buttonStyle(PlainButtonStyle())
        .fullScreenCover(isPresented: $showPremiumScreen) {
            PremiumScreen()
        }
        .sheet(isPresented: $showRewardOffers) {
            FreeRewardsSheet()
        }
        
    }
}

struct FeatureBadge: View {
    let text: String
    @Environment(\.appTheme) private var theme
    
    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundColor(theme.primary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(theme.primaryContainer.opacity(0.3))
            )
    }
}

struct UpgradeToPremiumCard_Previews: PreviewProvider {
    static var previews: some View {
        UpgradeToPremiumCard()
            .environmentObject(ThemeManager.shared)
    }
}
