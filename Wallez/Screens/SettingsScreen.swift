import SwiftUI

struct SettingsScreen: View {
    var isEmbedded: Bool = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var systemColorScheme
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var settingsViewModel = SettingsViewModel()

    private var theme: AppColorScheme { themeManager.theme }

    private var resolvedColorScheme: ColorScheme {
        theme.themeType == .dark ? .dark : .light
    }

    var body: some View {
        ZStack(alignment: .top) {
            WallezBackgroundView()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    settingsHeader

                    ProfileSection()

                    // Premium/Subscription Section
                    PremiumSection()

                    // Display Settings Section (theme)
                    DisplaySettingsSection(settingsViewModel: settingsViewModel)

                    // Content & Data Section
                    ContentDataSection(settingsViewModel: settingsViewModel)

                    // Notifications Section
                    NotificationsSection(settingsViewModel: settingsViewModel)

                    // Info & More Section
                    InfoMoreSection(settingsViewModel: settingsViewModel)

                    // Version Information
                    VersionInfoView(settingsViewModel: settingsViewModel)
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, isEmbedded ? 110 : 40)
            }
        }
        .environment(\.appTheme, themeManager.theme)
        .preferredColorScheme(resolvedColorScheme)
        // Sheet presentations for dialogs
        .sheet(isPresented: $settingsViewModel.showingPrivacyPolicy) {
            PrivacyPolicySheet()
        }
        .sheet(isPresented: $settingsViewModel.showingTermsOfUse) {
            TermsOfUseSheet()
        }
        .sheet(isPresented: $settingsViewModel.showingAboutLicenses) {
            AboutLicensesSheet()
        }
        .sheet(isPresented: $settingsViewModel.showingFeatureRequest) {
            FeatureRequestDialog(settingsViewModel: settingsViewModel)
        }
        .sheet(isPresented: $settingsViewModel.showingReportIssue) {
            ReportIssueDialog(settingsViewModel: settingsViewModel)
        }
        .fullScreenCover(isPresented: $settingsViewModel.showPremiumScreen) {
            PremiumScreen()
        }
    }

    private var settingsHeader: some View {
        HStack(spacing: 12) {
            if !isEmbedded {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(theme.onSurface)
                        .frame(width: 44, height: 44)
                        .glassPill(shape: Circle())
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(isEmbedded ? "Profile" : "Settings")
                    .font(.poppins(26, weight: .bold))
                    .wallezHeaderTitle(colorScheme: systemColorScheme)
                Text("Account & preferences")
                    .font(.poppins(13, weight: .regular))
                    .foregroundColor(theme.onSurfaceVariant)
            }

            Spacer()
        }
        .padding(.top, 8)
    }
}

// Helper extension to get app version
extension Bundle {
    var appVersion: String {
        if let version = infoDictionary?["CFBundleShortVersionString"] as? String {
            return version
        }
        return "1.0"
    }
}

// Custom ViewModifier for scrollContentBackground availability
struct ScrollBackgroundModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.scrollContentBackground(.hidden)
        } else {
            content
        }
    }
} 
