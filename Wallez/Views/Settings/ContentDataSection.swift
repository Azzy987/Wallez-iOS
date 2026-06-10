import SwiftUI

struct ContentDataSection: View {
    @StateObject private var settingsViewModel: SettingsViewModel
    @StateObject private var userManager = UserManager.shared
    @Environment(\.appTheme) private var theme
    @State private var showSignInSheet = false
    
    init(settingsViewModel: SettingsViewModel) {
        self._settingsViewModel = StateObject(wrappedValue: settingsViewModel)
    }
    
    var body: some View {
        VStack(spacing: 16) {
            SettingsSectionHeader(title: "Content & Data")
            
            VStack(spacing: 0) {
                // Sync Favorites (Premium only)
                SettingsRow(
                    icon: "icloud.and.arrow.up.fill",
                    iconColor: WallezBrand.accentColor,
                    title: "Sync Favorites",
                    subtitle: getSyncSubtitle(),
                    action: {
                        if !userManager.isSignedIn {
                            showSignInSheet = true
                        } else if userManager.isPremium {
                            settingsViewModel.syncFavorites()
                        } else {
                            // Show premium required alert
                            settingsViewModel.showPremiumRequired = true
                        }
                    },
                    isLast: true
                )
            }
            .wallezSettingsCard()
        }
        .sheet(isPresented: $showSignInSheet) {
            SignInSheet()
                .environment(\.appTheme, theme)
        }
        .alert("Premium Required", isPresented: $settingsViewModel.showPremiumRequired) {
            Button("Cancel", role: .cancel) { }
            Button("Upgrade") {
                settingsViewModel.showPremiumScreen = true
            }
        } message: {
            Text("Cloud sync is a premium feature. Upgrade to sync your favorites across all devices.")
        }
    }
    
    // MARK: - Helper Methods
    
    private func getSyncSubtitle() -> String {
        if !userManager.isSignedIn {
            return "Sign in to sync favorites"
        } else if !userManager.isPremium {
            return "Premium required to sync favorites"
        } else {
            return "Sync favorites across devices"
        }
    }
}
