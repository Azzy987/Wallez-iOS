import SwiftUI

// MARK: - Privacy Policy Sheet (native — no WebView)

struct PrivacyPolicySheet: View {
    var body: some View {
        LegalDocumentView(
            title: "Privacy Policy",
            content: Self.privacyPolicyText
        )
    }

    private static let privacyPolicyText = """
Privacy Policy for Wallez
Effective Date: 10th March 2026

Wallez ("we", "our", or "us") respects your privacy. This Privacy Policy explains how your information is collected, used, and protected when you use our iOS application Wallez.

By using the app, you agree to the terms of this Privacy Policy.

1. Information We Collect

a. Information Collected Automatically
When you use our app, we automatically collect certain information, including:
• Device Information (model, OS version, unique identifiers)
• Usage Data (wallpapers viewed/downloaded, interactions, time spent)
• Crash Reports and Diagnostics (to improve app stability)
• Ad Identifiers (used for advertising and analytics)

b. Firebase Services
We use several Firebase tools:
• Firebase Firestore: For fetching wallpapers and app content.
• Firebase Remote Config: To update app settings and features dynamically.
• Firebase Cloud Messaging (FCM): To send push notifications.

These services collect data in accordance with Firebase's Privacy and Security policies.

c. AdMob
We use Google AdMob to serve ads within the app. AdMob may collect information such as:
• Device identifiers
• Ad interactions
• Approximate location (for contextual ad targeting)

2. Permissions We Use

The app requests the following permissions:
• Network Access: To fetch data and show ads.
• Photo Library Access: To save wallpapers.
• Notifications: To send you alerts and updates.
• Tracking (ATT): To serve personalized and relevant ads via AdMob.

We do not collect or access any personal files, contacts, or sensitive user data.

3. How We Use Your Information

We use the data collected to:
• Provide and enhance the user experience.
• Deliver push notifications about new features or wallpapers.
• Improve app performance and fix bugs.
• Show relevant, non-intrusive advertisements using AdMob.

4. Sharing of Information

We do not sell, rent, or trade your personal data. We may share anonymous usage data with:
• Firebase (for analytics and backend services)
• AdMob / Google (for displaying ads)
• Analytics Tools (for improving user experience)

5. Children's Privacy

Our app is not intended for children under 13. We do not knowingly collect personal information from children. If we become aware of such data, we will delete it promptly.

6. Data Retention

We retain usage and analytics data only as long as necessary to fulfill the purposes outlined in this policy, or as required by law. Wallpapers downloaded from the app remain on your device until manually deleted.

7. Your Choices

• You can disable notifications via your device settings.
• You can revoke app permissions at any time through system settings.
• You may opt out of personalized ads through your device's tracking settings.
• Uninstalling the app will stop all data collection.

8. Security

We use industry-standard security practices to protect your data. However, no method of transmission over the Internet is 100% secure.

9. Changes to This Policy

We may update this Privacy Policy from time to time. Updates will be posted here, and major changes may be communicated through the app.

10. Contact Us

If you have any questions or concerns, feel free to contact us:

Email: droidates@gmail.com
Website: https://droidates.com
"""
}

// MARK: - Terms of Use Sheet (native — no WebView)

struct TermsOfUseSheet: View {
    var body: some View {
        LegalDocumentView(
            title: "Terms of Use",
            content: Self.termsText
        )
    }

    private static let termsText = """
Terms of Use — Wallez
Last updated: February 10, 2026

Welcome to Wallez, developed by Droidates. By downloading or using the app, you agree to the following Terms of Use. If you do not agree, please do not use the app.

1. Wallpaper Usage

Exclusive Wallpapers
Wallpapers labeled as "Exclusive" are original creations by Droidates. These are provided for personal use only. You may set them as your device wallpaper but may not copy, redistribute, modify, or use them for commercial purposes without explicit permission.

Sourced Wallpapers
Other wallpapers are collected from publicly available sources (such as HDQWalls, WallpaperAccess, Twitter, Unsplash, and official device manufacturer websites). These are intended solely for personal, non-commercial use within the app.

If you are the rightful owner of any content and wish it to be removed, please contact us at droidates@gmail.com with proof of ownership, and we will take prompt action.

2. Restrictions

By using the app, you agree not to:
• Use wallpapers for resale, printing, or commercial distribution.
• Re-host the images on other platforms or websites.
• Attempt to reverse engineer, modify, or copy any part of the app.
• Violate any local or international copyright laws.

3. Third-Party Libraries & Services

Wallez uses open-source libraries and services including but not limited to:
• Firebase (Firestore, Storage, Analytics, Messaging, Remote Config, Auth)
• Google Sign-In
• Google AdMob
• SwiftUI, UIKit, and other Apple frameworks

All third-party libraries are used under their respective open-source licenses such as Apache License 2.0.

4. Privacy & Data Usage

We value your privacy. Please review our Privacy Policy to understand what data we collect and how it's used. In short:
• We use Firebase Analytics to understand app usage.
• Firebase Remote Config allows us to customize content dynamically.
• Firebase Messaging is used to send notifications.
• We display ads through Google AdMob.
• We do not sell your personal data or access sensitive permissions without your consent.

5. Permissions

To provide functionality, the app requests the following permissions:
• Network Access (to fetch wallpapers)
• Photo Library Access (to save wallpapers)
• Notifications (to send push notifications)
• Tracking (for personalized ads via AdMob)

All permissions are only used to support app features and enhance user experience.

6. In-App Purchases

Some features, such as access to premium/exclusive wallpapers or ad removal, may be offered via in-app purchases. All purchases are handled through Apple and are subject to Apple's payment policies.

7. Contact

If you have any questions, copyright concerns, or feature requests, feel free to contact us:

Email: droidates@gmail.com
Website: https://droidates.com

8. Changes to These Terms

We may update these Terms of Use from time to time. Changes will be posted on this page, and your continued use of the app implies agreement with the latest version.
"""
}

// MARK: - About & Licenses Sheet (native — no WebView)

struct AboutLicensesSheet: View {
    var body: some View {
        LegalDocumentView(
            title: "Licenses & Credits",
            content: Self.licensesText
        )
    }

    private static let licensesText = """
Wallez — Licenses & Credits

Wallpapers
Wallez provides a curated collection of high-quality wallpapers sourced from various platforms.

Exclusive Wallpapers
Some wallpapers in this app are exclusively created by the developer of Wallez. These are original works and are not available anywhere else. Redistribution or commercial use of these exclusive wallpapers is strictly prohibited without prior permission.

Sourced Wallpapers
Other wallpapers are collected from publicly available sources for personal use:
• HDQWalls
• WallpaperAccess
• Twitter (various creators)
• Unsplash (licensed under Unsplash License — free for commercial and personal use)
• Official manufacturer websites for brand-themed wallpapers

Disclaimer: All wallpapers remain the property of their respective owners. If you own any content and wish it to be removed, please contact us at droidates@gmail.com and we will take immediate action.

Open Source Libraries

Below is the list of open-source libraries used in this app, along with their respective licenses:

Firebase SDKs (Firestore, Auth, Analytics, Remote Config, Messaging, Storage)
• Firebase by Google
• License: Apache License 2.0

Google Mobile Ads SDK (AdMob)
• AdMob by Google
• License: Google APIs Terms of Service

Google Sign-In SDK
• License: Google APIs Terms of Service

Swift Protobuf
• Apple / Google
• License: Apache License 2.0

SwiftUI, UIKit, CoreData, Combine
• Apple frameworks (system libraries)

Contact

If you have any questions, copyright concerns, or issues, please contact us:

Email: droidates@gmail.com
Website: https://droidates.com
"""
}

// MARK: - Shared Legal Document Renderer

private struct LegalDocumentView: View {
    let title: String
    let content: String
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            WallezBackgroundView()

            VStack(spacing: 0) {
                legalHeader

                ScrollView(showsIndicators: false) {
                    Text(content)
                        .font(.system(size: 15))
                        .foregroundColor(theme.onSurface)
                        .lineSpacing(5)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(22)
                        .frame(maxWidth: .infinity, minHeight: 620, alignment: .topLeading)
                        .background(
                            Color.clear.wallezGlass(
                                in: RoundedRectangle(cornerRadius: 28, style: .continuous),
                                shadow: 16
                            )
                        )
                        .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                        .padding(.horizontal, 10)
                        .padding(.bottom, 24)
                }
            }
        }
        .preferredColorScheme(colorScheme)
    }

    private var legalHeader: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(theme.onSurface)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .glassPill(shape: Circle())
            .wallezChromeStroke(in: Circle())

            Text(title)
                .font(.system(size: 20, weight: .bold))
                .wallezHeaderTitle(colorScheme: colorScheme)
                .lineLimit(1)

            Spacer(minLength: 0)

            Button("Done") { dismiss() }
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(WallezBrand.onAccent)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Capsule().fill(WallezBrand.accentGradient))
                .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }
}
