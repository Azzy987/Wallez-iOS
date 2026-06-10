import SwiftUI

struct ProCollectionBadge: View {
    var label: String = "Pro"
    var compact: Bool = false

    var body: some View {
        HStack(spacing: compact ? 2 : 4) {
            Image(systemName: "crown.fill")
                .font(.system(size: compact ? 8 : 10, weight: .bold))
            if !compact {
                Text(label.uppercased())
                    .font(.system(size: 10, weight: .heavy))
            }
        }
        .foregroundColor(.white)
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, compact ? 3 : 4)
        .background(
            LinearGradient(
                colors: [Color(red: 0.95, green: 0.75, blue: 0.2), Color(red: 0.85, green: 0.45, blue: 0.1)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(Capsule())
        .shadow(color: Color.orange.opacity(0.35), radius: 3, x: 0, y: 1)
    }
}

struct ProLockOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
            VStack(spacing: 6) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 18, weight: .semibold))
                ProCollectionBadge(compact: true)
            }
            .foregroundColor(.white)
        }
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 16) {
        ProCollectionBadge()
        ProCollectionBadge(label: "Exclusive", compact: true)
    }
    .padding()
    .background(Color.black)
}
#endif
