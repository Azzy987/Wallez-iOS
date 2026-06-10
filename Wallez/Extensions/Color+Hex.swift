import SwiftUI

extension Color {
    public init(hex: String) {
        let rgbHex = hex.firestoreColorRGBHex
        var int: UInt64 = 0
        Scanner(string: rgbHex).scanHexInt64(&int)

        let r = Double((int & 0xFF0000) >> 16) / 255.0
        let g = Double((int & 0x00FF00) >> 8) / 255.0
        let b = Double(int & 0x0000FF) / 255.0

        self.init(red: r, green: g, blue: b)
    }
}

extension String {
    /// Firestore + search key: `0xFFRRGGBB` (uppercase).
    var firestoreColorCanonical: String {
        var cleaned = trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if cleaned.hasPrefix("0X") {
            cleaned = String(cleaned.dropFirst(2))
        }
        if cleaned.count == 8 {
            cleaned = String(cleaned.dropFirst(2))
        } else if cleaned.count == 6 {
            // already RRGGBB
        } else if cleaned.hasPrefix("FF") && cleaned.count == 8 {
            cleaned = String(cleaned.dropFirst(2))
        }
        if cleaned.count == 6 {
            return "0xFF\(cleaned)"
        }
        return self
    }

    /// 6-char `RRGGBB` for rendering swatches in the UI.
    var firestoreColorRGBHex: String {
        let canonical = firestoreColorCanonical
        if canonical.hasPrefix("0xFF"), canonical.count == 10 {
            return String(canonical.dropFirst(4))
        }
        if canonical.hasPrefix("0x"), canonical.count == 8 {
            return String(canonical.dropFirst(2))
        }
        return trimmingCharacters(in: CharacterSet.alphanumerics.inverted).uppercased()
    }

    var isFirestoreColorToken: Bool {
        firestoreColorCanonical.hasPrefix("0xFF") && firestoreColorCanonical.count == 10
    }
}
