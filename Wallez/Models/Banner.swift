import Foundation

struct Banner: Identifiable {
    let id: String
    let name: String
    let imageUrl: String
    let wallpaperId: String
    let sortOrder: Int
    
    init(id: String, data: [String: Any]) {
        self.id = id
        self.name = data["bannerName"] as? String ?? ""
        // Support both legacy (`bannerUrl`) and new admin schema (`imageUrl`).
        self.imageUrl =
            (data["bannerUrl"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (data["imageUrl"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? (data["thumbnail"] as? String).flatMap { $0.isEmpty ? nil : $0 }
            ?? ""
        // Banner doc ID matches Wallez/{id} when created from admin upload.
        self.wallpaperId = (data["wallpaperId"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? id
        self.sortOrder = data["sortOrder"] as? Int ?? 0
    }
}
