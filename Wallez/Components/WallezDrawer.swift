import SwiftUI

struct WallezDrawer: View {
    @Binding var isPresented: Bool
    var onSettings: () -> Void
    var onRecentlyViewed: () -> Void
    var onPremium: () -> Void
    var onRateApp: () -> Void
    var onShareApp: () -> Void
    var onPrivacyPolicy: () -> Void

    @Environment(\.appTheme) private var theme
    @State private var dragOffset: CGFloat = 0

    private let panelWidth: CGFloat = min(UIScreen.main.bounds.width * 0.82, 320)

    var body: some View {
        ZStack(alignment: .leading) {
            if isPresented {
                Color.black.opacity(0.45)
                    .ignoresSafeArea()
                    .onTapGesture { close() }

                drawerPanel
                    .offset(x: dragOffset)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                dragOffset = min(0, value.translation.width)
                            }
                            .onEnded { value in
                                if value.translation.width < -80 {
                                    close()
                                } else {
                                    withAnimation(WallezAnimation.pillSpring) { dragOffset = 0 }
                                }
                            }
                    )
                    .transition(.move(edge: .leading))
            }
        }
        .animation(WallezAnimation.pillSpring, value: isPresented)
    }

    private var drawerPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                Image("LaunchImage")
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 36, height: 36)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("wallez")
                        .font(.poppins(20, weight: .bold))
                        .foregroundColor(theme.onSurface)
                    Text("Wallpapers for your mood")
                        .font(.poppins(12, weight: .regular))
                        .foregroundColor(theme.onSurfaceVariant)
                }

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 56)
            .padding(.bottom, 24)

            Divider().opacity(0.3)

            VStack(spacing: 4) {
                drawerRow(icon: "gearshape.fill", iconColor: WallezBrand.accentColor, title: "Settings") {
                    close()
                    onSettings()
                }
                drawerRow(icon: "clock.fill", iconColor: WallezBrand.accentColor, title: "Recently Viewed") {
                    close()
                    onRecentlyViewed()
                }
                drawerRow(icon: "crown.fill", iconColor: WallezBrand.accentColor, title: "Premium") {
                    close()
                    onPremium()
                }
                drawerRow(icon: "star.fill", iconColor: WallezBrand.accentColor, title: "Rate App") {
                    close()
                    onRateApp()
                }
                drawerRow(icon: "square.and.arrow.up", iconColor: WallezBrand.accentColor, title: "Share App") {
                    close()
                    onShareApp()
                }
                drawerRow(icon: "hand.raised.fill", iconColor: WallezBrand.accentColor, title: "Privacy Policy") {
                    close()
                    onPrivacyPolicy()
                }
            }
            .padding(.top, 12)

            Spacer()
        }
        .frame(width: panelWidth)
        .frame(maxHeight: .infinity)
        .background {
            Rectangle()
                .fill(.ultraThinMaterial)
                .overlay(
                    LinearGradient(
                        colors: [theme.surface.opacity(0.5), theme.background.opacity(0.3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .ignoresSafeArea()
    }

    private func drawerRow(
        icon: String,
        iconColor: Color,
        title: String,
        subtitle: String? = nil,
        disabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(iconColor)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.poppins(16, weight: .medium))
                        .foregroundColor(disabled ? theme.onSurfaceVariant : theme.onSurface)
                    if let subtitle {
                        Text(subtitle)
                            .font(.poppins(12, weight: .regular))
                            .foregroundColor(theme.onSurfaceVariant)
                    }
                }

                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.55 : 1)
    }

    private func close() {
        withAnimation(WallezAnimation.pillSpring) {
            dragOffset = 0
            isPresented = false
        }
    }
}
