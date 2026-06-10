import Foundation

struct ChronoPhase: Codable, Equatable, Identifiable {
    let phase: String
    let imageUrl: String
    let thumbnail: String
    let startHour: Int
    let endHour: Int

    var id: String { phase }

    var displayName: String {
        phase.capitalized
    }

    var iconName: String {
        switch phase.lowercased() {
        case "dawn", "morning": return "sunrise.fill"
        case "day", "afternoon": return "sun.max.fill"
        case "dusk", "evening": return "sunset.fill"
        case "night": return "moon.stars.fill"
        default: return "clock.fill"
        }
    }

    func contains(hour: Int) -> Bool {
        if startHour <= endHour {
            return hour >= startHour && hour < endHour
        }
        return hour >= startHour || hour < endHour
    }

    static func decodeList(from data: [[String: Any]]) -> [ChronoPhase] {
        data.compactMap { dict in
            guard let phase = dict["phase"] as? String,
                  let imageUrl = dict["imageUrl"] as? String else { return nil }
            let thumbnail = dict["thumbnail"] as? String ?? imageUrl
            let startHour = (dict["startHour"] as? Int) ?? (dict["startHour"] as? Int64).map(Int.init) ?? 0
            let endHour = (dict["endHour"] as? Int) ?? (dict["endHour"] as? Int64).map(Int.init) ?? 24
            return ChronoPhase(
                phase: phase,
                imageUrl: imageUrl,
                thumbnail: thumbnail,
                startHour: startHour,
                endHour: endHour
            )
        }
    }
}
