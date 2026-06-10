import SwiftUI

struct WallezAppTopBar: View {
    var title: String? = nil
    var showLogo: Bool = false
    var overlayStyle: Bool = false
    var onDrawer: () -> Void
    var onRecentlyViewed: () -> Void
    var onSearch: () -> Void

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    private var foreground: Color {
        overlayStyle ? .white : theme.onSurface
    }

    private var leadingIconSize: CGFloat { overlayStyle ? 18 : 20 }
    private var actionIconSize: CGFloat { overlayStyle ? 18 : 18 }
    private var buttonSize: CGFloat { overlayStyle ? 38 : 48 }
    private var titleSize: CGFloat { overlayStyle ? 17 : 22 }
    private var actionPillHorizontalPadding: CGFloat { overlayStyle ? 3 : 6 }
    private var actionPillVerticalPadding: CGFloat { overlayStyle ? 0 : 2 }

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onDrawer) {
                Image(systemName: "line.3.horizontal")
                    .font(.system(size: leadingIconSize, weight: .semibold))
                    .foregroundColor(foreground)
                    .frame(width: buttonSize, height: buttonSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showLogo {
                HStack(spacing: 8) {
                    Image("LaunchImage")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 28, height: 28)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Text("wallez")
                        .font(.poppins(titleSize, weight: .bold))
                        .foregroundColor(foreground)
                }
            } else if let title {
                Text(title)
                    .font(.poppins(titleSize, weight: .bold))
                    .foregroundColor(foreground)
            }

            Spacer()

            HStack(spacing: 4) {
                Button(action: onRecentlyViewed) {
                    Image(systemName: "clock")
                        .font(.system(size: actionIconSize, weight: .semibold))
                        .foregroundColor(Color(hex: "FF9500"))
                        .frame(width: buttonSize, height: buttonSize)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Button(action: onSearch) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: actionIconSize, weight: .semibold))
                        .foregroundColor(foreground)
                        .frame(width: buttonSize, height: buttonSize)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, actionPillHorizontalPadding)
            .padding(.vertical, actionPillVerticalPadding)
            .background { actionPillBackground }
            .contentShape(Capsule())
        }
        .padding(.horizontal, 16)
    }

    @ViewBuilder
    private var actionPillBackground: some View {
        if overlayStyle {
            Color.clear.wallezGlass(in: Capsule(), shadow: 8)
                .environment(\.colorScheme, .dark)
        } else {
            Color.clear.glassPill(shape: Capsule())
        }
    }
}
