import SwiftUI

struct PremiumScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @State private var dragOffset: CGFloat = 0

    var body: some View {
        PaywallContentView(
            showCloseButton: true,
            onDismiss: { dismiss() }
        )
        .offset(y: max(0, dragOffset))
        .gesture(
            DragGesture()
                .onChanged { value in
                    if value.translation.height > 0 { dragOffset = value.translation.height }
                }
                .onEnded { value in
                    if value.translation.height > 150 {
                        dismiss()
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { dragOffset = 0 }
                    }
                }
        )
    }
}


enum PremiumPlan: CaseIterable {
    case monthly
    case yearly

    var title: String { self == .monthly ? "Monthly" : "Yearly" }
    var subtitle: String { self == .monthly ? "$2.99 per month" : "$14.99 per year" }
    var period: String { self == .monthly ? "month" : "year" }
    var rawValue: String { self == .monthly ? "monthly" : "yearly" }

    init?(rawValue: String) {
        switch rawValue {
        case "monthly": self = .monthly
        case "yearly": self = .yearly
        default: return nil
        }
    }
}

#Preview {
    PremiumScreen()
        .environmentObject(ThemeManager.shared)
}
