import SwiftUI

struct ToastView: View {
    let message: String
    let type: ToastType
    @Binding var isPresented: Bool
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil
    @Environment(\.appTheme) private var theme
    
    enum ToastType {
        case favorite
        case unfavorite
        case download
        case share
        case error
        case info
        
        var icon: String {
            switch self {
            case .favorite: return "heart.fill"
            case .unfavorite: return "heart.slash.fill"
            case .download: return "arrow.down.circle.fill"
            case .share: return "square.and.arrow.up.fill"
            case .error: return "exclamationmark.circle.fill"
            case .info: return "info.circle.fill"
            }
        }
        
        var iconColor: Color {
            switch self {
            case .favorite, .unfavorite: return .red
            case .download: return .green
            case .share: return .blue
            case .error: return .red
            case .info: return .blue
            }
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: type.icon)
                .font(.title3)
                .foregroundColor(type.iconColor)

            // Message
            Text(message)
                .font(.subheadline)
                .foregroundColor(.white)
                .lineLimit(1)

            Spacer(minLength: 8)

            // Optional action (e.g. "Open")
            if let actionLabel, let action {
                Button {
                    action()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        isPresented = false
                    }
                } label: {
                    Text(actionLabel)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(WallezBrand.onAccent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Capsule().fill(WallezBrand.accentGradient))
                }
                .buttonStyle(.plain)
            }

            // Close button
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isPresented = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.9))
                    .frame(width: 24, height: 24)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.clear.wallezGlass(in: Capsule(), shadow: 12)
            .environment(\.colorScheme, .dark))
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .transition(AnyTransition.move(edge: .bottom).combined(with: .opacity))
    }
}

