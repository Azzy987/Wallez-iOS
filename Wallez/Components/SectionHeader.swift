import SwiftUI

struct SectionHeader: View {
    let title: String
    let action: () -> Void

    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .wallezHeaderTitle(colorScheme: colorScheme)

            Spacer()

            Button(action: action) {
                HStack(spacing: 5) {
                    Text("More")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(WallezBrand.accentColor)
                .padding(.horizontal, 11)
                .padding(.vertical, 7)
                .background(Color.clear.wallezGlass(in: Capsule(), shadow: 7))
                .wallezChromeStroke(in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
} 
