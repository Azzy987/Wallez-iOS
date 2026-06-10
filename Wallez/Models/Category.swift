import Foundation

struct Category: Identifiable, Equatable {
    static let brandCategoryId = "Wallez"

    let id: String
    let name: String
    let subcategories: [String]
    let thumbnail: String
    let isPro: Bool
    let isChrono: Bool
    let sortOrder: Int
    let wallpaperCount: Int
    let badgeLabel: String?

    init(id: String, data: [String: Any]) {
        self.id = id
        let storedName = data["name"] as? String ?? ""
        self.name = storedName.isEmpty ? id : storedName
        self.subcategories = data["subcategories"] as? [String] ?? []
        self.thumbnail = data["thumbnail"] as? String ?? ""
        self.isPro = data["isPro"] as? Bool ?? false
        self.isChrono = data["isChrono"] as? Bool ?? false
        self.sortOrder = (data["sortOrder"] as? Int) ?? (data["sortOrder"] as? Int64).map(Int.init) ?? 0
        self.wallpaperCount = (data["wallpaperCount"] as? Int) ?? (data["wallpaperCount"] as? Int64).map(Int.init) ?? 0
        self.badgeLabel = data["badgeLabel"] as? String
    }

    /// Brand collection doc (Wallez) — not shown in the category grid.
    var isBrand: Bool {
        id == Self.brandCategoryId || name == Self.brandCategoryId
    }

    var displayBadge: String? {
        if let badgeLabel, !badgeLabel.isEmpty { return badgeLabel }
        if isPro { return "Pro" }
        if isChrono { return "Chrono" }
        return nil
    }
}

enum CategoryFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case trending = "Trending"
    case pro = "Pro"
    case chrono = "Chrono"

    var id: String { rawValue }
}
