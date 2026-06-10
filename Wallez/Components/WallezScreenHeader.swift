import SwiftUI

struct WallezScreenHeader: View {
    var title: String? = nil
    var subtitle: String? = nil
    var badge: String? = nil
    var onProfileTap: (() -> Void)? = nil
    var onTrailingTap: (() -> Void)? = nil
    var trailingIcon: String = "sparkles"

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image("LaunchImage")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Text("wallez")
                        .font(.poppins(22, weight: .bold))
                        .foregroundColor(theme.onSurface)
                }

                if let title {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.poppins(24, weight: .bold))
                            .foregroundColor(theme.onSurface)

                        if let badge {
                            Text(badge)
                                .font(.poppins(11, weight: .bold))
                                .foregroundColor(WallezBrand.onAccent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(WallezBrand.accentGradient))
                        }
                    }
                }

                if let subtitle {
                    Text(subtitle)
                        .font(.poppins(14, weight: .regular))
                        .foregroundColor(theme.onSurfaceVariant)
                }
            }

            Spacer()

            if let onTrailingTap {
                Button(action: onTrailingTap) {
                    Image(systemName: trailingIcon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(theme.onSurface)
                        .frame(width: 44, height: 44)
                        .wallezFloatingGlass(cornerRadius: 22)
                }
                .buttonStyle(.plain)
            }

            if let onProfileTap {
                Button(action: onProfileTap) {
                    Image(systemName: "person.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(theme.onSurface.opacity(0.85))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}
