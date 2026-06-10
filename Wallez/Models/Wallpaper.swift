import Foundation
import FirebaseFirestore

struct Wallpaper: Identifiable {
    let id: String
    let data: [String: Any]

    init(id: String, data: [String: Any]) {
        self.id = id
        self.data = data
    }

    var wallpaperName: String {
        data["wallpaperName"] as? String ?? ""
    }

    var thumbnail: String {
        data["thumbnail"] as? String ?? ""
    }

    var imageUrl: String {
        data["imageUrl"] as? String ?? ""
    }

    /// Primary category for indexed queries (`whereEqualTo`).
    var primaryCategory: String {
        if let primary = data["primaryCategory"] as? String, !primary.isEmpty {
            return primary
        }
        return categories.first ?? legacyCategory
    }

    /// All categories (multi-tag). Supports string or array in Firestore.
    var categories: [String] {
        if let arr = data["categories"] as? [String], !arr.isEmpty {
            return arr
        }
        let legacy = legacyCategory
        return legacy.isEmpty ? [] : [legacy]
    }

    /// Legacy single `category` field (Android / older docs).
    private var legacyCategory: String {
        data["category"] as? String ?? ""
    }

    var category: String {
        primaryCategory
    }

    var tags: [String] {
        data["tags"] as? [String] ?? []
    }

    var colors: [String] {
        data["colors"] as? [String] ?? []
    }

    var searchTokens: [String] {
        data["searchTokens"] as? [String] ?? []
    }

    var timestamp: Date {
        if let timestamp = data["timestamp"] as? Timestamp {
            return timestamp.dateValue()
        }
        return Date()
    }

    var dimensions: String {
        data["dimensions"] as? String ?? ""
    }

    var size: String {
        data["size"] as? String ?? ""
    }

    var source: String {
        data["source"] as? String ?? ""
    }

    var downloads: Int {
        (data["downloads"] as? Int) ?? (data["downloads"] as? Int64).map(Int.init) ?? 0
    }

    var views: Int {
        (data["views"] as? Int) ?? (data["views"] as? Int64).map(Int.init) ?? 0
    }

    var exclusive: Bool {
        data["exclusive"] as? Bool ?? false
    }

    var launchYear: Int {
        (data["launchYear"] as? Int) ?? (data["launchYear"] as? Int64).map(Int.init) ?? 0
    }

    var series: String {
        data["series"] as? String ?? ""
    }

    var depthEffect: Bool {
        data["depthEffect"] as? Bool ?? false
    }

    var subCategory: String {
        data["subCategory"] as? String ?? ""
    }

    var isChrono: Bool {
        data["isChrono"] as? Bool ?? false
    }

    var chronoPhases: [ChronoPhase] {
        guard let raw = data["chronoPhases"] as? [[String: Any]] else { return [] }
        return ChronoPhase.decodeList(from: raw)
    }

    var currentPhase: ChronoPhase? {
        ChronoManager.phase(for: chronoPhases, at: Date())
    }

    var currentDisplayImageURL: String {
        currentPhase?.imageUrl ?? imageUrl
    }

    var requiresPro: Bool {
        exclusive || (data["requiresPro"] as? Bool ?? false)
    }

    var snapshot: WallpaperSnapshot {
        WallpaperSnapshot(
            id: id,
            name: wallpaperName,
            thumbnailURL: thumbnail.isEmpty ? imageUrl : thumbnail,
            imageURL: currentDisplayImageURL,
            isChrono: isChrono,
            isPro: requiresPro,
            chronoPhases: chronoPhases
        )
    }

    var documentReference: DocumentReference? {
        nil
    }

    /// Client-side text search (no extra Firestore reads).
    func matchesSearchQuery(_ query: String) -> Bool {
        let q = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return false }
        if wallpaperName.lowercased().contains(q) { return true }
        if tags.contains(where: { $0.lowercased().contains(q) }) { return true }
        if categories.contains(where: { $0.lowercased().contains(q) }) { return true }
        if searchTokens.contains(where: { $0.lowercased().contains(q) }) { return true }
        if colors.contains(where: {
            $0.firestoreColorCanonical.lowercased().contains(q)
                || $0.firestoreColorRGBHex.lowercased().contains(q)
        }) { return true }
        return false
    }
}
