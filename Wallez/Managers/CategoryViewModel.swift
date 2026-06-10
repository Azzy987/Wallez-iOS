import SwiftUI
import FirebaseFirestore

@MainActor
class CategoryViewModel: ObservableObject {
    let category: Category

    @Published var availableSubcategories: [String] = []
    @Published var currentIndex: Int = 0

    private var paginators: [String: FirestorePaginator] = [:]

    var allSubcategories: [String] {
        ["All"] + availableSubcategories
    }

    init(category: Category) {
        self.category = category
        loadInitialData()
    }

    func paginator(for subcategory: String) -> FirestorePaginator {
        if let existingPaginator = paginators[subcategory] {
            return existingPaginator
        }
        let newPaginator = createPaginator(for: subcategory)
        paginators[subcategory] = newPaginator
        return newPaginator
    }

    func loadPaginator(for subcategory: String) {
        let p = paginator(for: subcategory)
        if p.wallpapers.isEmpty && !p.isLoading {
            p.loadInitialWallpapers()
        }
    }

    private func createPaginator(for subcategory: String) -> FirestorePaginator {
        let db = FirebaseManager.shared.db
        let query: Query
        var label = ""

        if subcategory == "All" {
            if category.name == "Depth Effect" {
                query = db.collection(AppConfig.homeCollection)
                    .whereField("depthEffect", isEqualTo: true)
                    .order(by: "timestamp", descending: true)
                label = "\(AppConfig.homeCollection)/depthEffect=true"
            } else {
                query = db.collection(AppConfig.homeCollection)
                    .whereField("primaryCategory", isEqualTo: category.name)
                    .order(by: "timestamp", descending: true)
                label = "\(AppConfig.homeCollection)/primaryCategory=\(category.name)"
            }
        } else if category.name == "Depth Effect" {
            query = db.collection(AppConfig.homeCollection)
                .whereField("depthEffect", isEqualTo: true)
                .whereField("subCategory", isEqualTo: subcategory)
                .order(by: "timestamp", descending: true)
            label = "\(AppConfig.homeCollection)/depthEffect=true/sub=\(subcategory)"
        } else {
            query = db.collection(AppConfig.homeCollection)
                .whereField("primaryCategory", isEqualTo: category.name)
                .whereField("subCategory", isEqualTo: subcategory)
                .order(by: "timestamp", descending: true)
            label = "\(AppConfig.homeCollection)/primaryCategory=\(category.name)/sub=\(subcategory)"
        }

        let p = FirestorePaginator(baseQuery: query)
        p.debugLabel = label
        return p
    }

    private func loadInitialData() {
        let filtered = category.subcategories.filter { $0.lowercased() != "none" }
        if !filtered.isEmpty {
            availableSubcategories = filtered
        }
    }
}
