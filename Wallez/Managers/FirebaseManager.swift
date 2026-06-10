import SwiftUI
import Firebase
import FirebaseFirestore

class FirebaseManager: ObservableObject {
    static let shared = FirebaseManager()
    let db = Firestore.firestore()
    
    @Published var wallpapers: [Wallpaper] = []
    @Published var banners: [Banner] = []
    @Published var categories: [Category] = []
    @Published var trendingWallpapers: [Wallpaper] = []
    @Published var paywallBanners: [String] = []
    @Published private(set) var tags: [Tag] = []
    @Published private(set) var colors: [ColorItem] = []
    @Published private(set) var isLoading = false
    @Published private(set) var isInitialized = false
    private var isBootstrapping = false
    private var isLoadingPaywallBanners = false
    private let catalogCacheMaxAge: TimeInterval = 30 * 60
    private let paywallBannerCacheKey = "wallez.paywallBannerURLs.v1"
    private let paywallBannerRefreshKey = "wallez.paywallBannerURLs.lastRefresh"
    
    private init() {
        paywallBanners = UserDefaults.standard.stringArray(forKey: paywallBannerCacheKey) ?? []
        print("🔥 FirebaseManager: Initializing...")
    }

    /// Called from .task{} after first frame — configures Firestore and fetches data.
    /// Keeping Firestore SDK init out of init() means the singleton can be referenced
    /// as a @StateObject without touching Firestore on the main thread at launch.
    func initialize() {
        guard !isBootstrapping else {
            print("⏭️ FirebaseManager.initialize() already in progress, skipping duplicate call")
            return
        }
        isBootstrapping = true
        print("🚀 FirebaseManager.initialize() called")
        let start = Date()

        // Firestore settings are configured in AppDelegate.didFinishLaunchingWithOptions
        // — they must be set before any query runs, and screens may query before
        // initialize() is called.

        db.enableNetwork { error in
            if let error = error {
                AppLogger.error(AppLogger.firebase, "Firebase network error: \(error)")
            } else {
                print("✅ Firebase network enabled in \(Date().timeIntervalSince(start))s")
            }
            self.isBootstrapping = false
        }

        fetchHomeData()
        prefetchCategoriesIfNeeded()
    }

    /// Load categories early so the Collections tab does not wait on first tap.
    private func prefetchCategoriesIfNeeded() {
        guard categories.isEmpty else { return }
        fetchCategories()
    }
    
    func fetchHomeData(forceRefresh: Bool = false) {
        print("📊 FirebaseManager.fetchHomeData() started")
        let startTime = Date()

        // Mark as initialized immediately to prevent blocking the UI
        DispatchQueue.main.async {
            self.isInitialized = true
            print("✅ App marked as initialized (UI unblocked) - \(Date().timeIntervalSince(startTime))s")
        }

        // Skip if already loaded
        guard wallpapers.isEmpty else {
            print("⏭️ Data already loaded, skipping fetch")
            return
        }

        // 1. Load disk cache immediately on main thread substitute
        WallpaperDiskCache.shared.loadAsync(forKey: WallpaperDiskCache.homeKey) { [weak self] cached in
            DispatchQueue.main.async {
                if let cached = cached, !cached.isEmpty {
                    self?.wallpapers = cached
                    self?.rebuildFacetsFromLoadedWallpapers()
                    print("📀 Disk cache hit: \(cached.count) home wallpapers")
                }
            }
        }
        WallpaperDiskCache.shared.loadAsync(forKey: WallpaperDiskCache.trendingKey) { [weak self] cached in
            DispatchQueue.main.async {
                if let cached = cached, !cached.isEmpty {
                    self?.trendingWallpapers = cached
                    self?.rebuildFacetsFromLoadedWallpapers()
                    print("📀 Disk cache hit: \(cached.count) trending wallpapers")
                }
            }
        }

        DispatchQueue.main.async {
            self.isLoading = true
        }

        let hasFreshHomeCache = !forceRefresh && WallpaperDiskCache.shared.isFresh(
            forKey: WallpaperDiskCache.homeKey,
            maxAge: catalogCacheMaxAge
        )
        let hasFreshTrendingCache = !forceRefresh && WallpaperDiskCache.shared.isFresh(
            forKey: WallpaperDiskCache.trendingKey,
            maxAge: catalogCacheMaxAge
        )

        if hasFreshHomeCache && hasFreshTrendingCache {
            Task {
                // Give the disk-cache callbacks one frame to publish before ending loading.
                try? await Task.sleep(nanoseconds: 250_000_000)
                await fetchBannersAsync(allowServerFallback: false)
                await MainActor.run {
                    self.rebuildFacetsFromLoadedWallpapers()
                    self.isLoading = false
                    print("📀 Fresh disk cache used; skipped automatic catalog Firestore refresh")
                }
            }
            return
        }

        // 2. Fetch from network in background, refresh only if data changed
        Task {
            print("🔄 Starting parallel data fetch...")
            let taskStart = Date()

            await withTaskGroup(of: Void.self) { group in
                group.addTask {
                    let start = Date()
                    await self.fetchWallpapersAsync(forceRefresh: forceRefresh)
                    print("✅ Wallpapers loaded in \(Date().timeIntervalSince(start))s")
                }
                group.addTask {
                    let start = Date()
                    await self.fetchBannersAsync(forceRefresh: forceRefresh)
                    print("✅ Banners loaded in \(Date().timeIntervalSince(start))s")
                }
                group.addTask {
                    let start = Date()
                    await self.fetchTrendingWallpapersAsync(forceRefresh: forceRefresh)
                    print("✅ Trending loaded in \(Date().timeIntervalSince(start))s")
                }
            }

            await MainActor.run {
                self.rebuildFacetsFromLoadedWallpapers()
                self.isLoading = false
                print("🎉 All data loaded in \(Date().timeIntervalSince(taskStart))s")
                print("📈 Total time from start: \(Date().timeIntervalSince(startTime))s")
            }
        }
    }
    
    // Async versions for parallel loading
    private func fetchWallpapersAsync(forceRefresh: Bool = false) async {
        do {
            // Use Firestore cache first, fall back to server
            var snapshot: QuerySnapshot
            if forceRefresh {
                snapshot = try await db.collection(AppConfig.homeCollection)
                    .order(by: "timestamp", descending: true)
                    .limit(to: PaginationUtils.PAGE_SIZE)
                    .getDocuments(source: .server)
            } else {
                do {
                    let cached = try await db.collection(AppConfig.homeCollection)
                        .order(by: "timestamp", descending: true)
                        .limit(to: PaginationUtils.PAGE_SIZE)
                        .getDocuments(source: .cache)
                    if cached.documents.isEmpty {
                        snapshot = try await db.collection(AppConfig.homeCollection)
                            .order(by: "timestamp", descending: true)
                            .limit(to: PaginationUtils.PAGE_SIZE)
                            .getDocuments(source: .server)
                    } else {
                        snapshot = cached
                    }
                } catch {
                    snapshot = try await db.collection(AppConfig.homeCollection)
                        .order(by: "timestamp", descending: true)
                        .limit(to: PaginationUtils.PAGE_SIZE)
                        .getDocuments(source: .server)
                }
            }

            let loaded = snapshot.documents.map { Wallpaper(id: $0.documentID, data: $0.data()) }
            await MainActor.run { self.wallpapers = loaded }

            // Save first page to disk cache (only if changed)
            if !loaded.isEmpty {
                WallpaperDiskCache.shared.save(loaded, forKey: WallpaperDiskCache.homeKey)
            }
        } catch {
            AppLogger.error(AppLogger.firebase, "fetchWallpapersAsync failed: \(error.localizedDescription)")
        }
    }

    private func fetchBannersAsync(forceRefresh: Bool = false, allowServerFallback: Bool = true) async {
        do {
            var snapshot: QuerySnapshot
            if forceRefresh {
                snapshot = try await db.collection(AppConfig.bannersCollection)
                    .order(by: "sortOrder", descending: false)
                    .getDocuments(source: .server)
            } else {
                do {
                    snapshot = try await db.collection(AppConfig.bannersCollection)
                        .order(by: "sortOrder", descending: false)
                        .getDocuments(source: .cache)
                    if snapshot.documents.isEmpty && allowServerFallback {
                        snapshot = try await db.collection(AppConfig.bannersCollection)
                            .order(by: "sortOrder", descending: false)
                            .getDocuments(source: .server)
                    }
                } catch {
                    guard allowServerFallback else { return }
                    snapshot = try await db.collection(AppConfig.bannersCollection)
                        .order(by: "sortOrder", descending: false)
                        .getDocuments(source: .server)
                }
            }
            
            let loaded = snapshot.documents.map { doc in
                Banner(id: doc.documentID, data: doc.data())
            }
            await MainActor.run {
                self.banners = loaded
            }
        } catch {
            // Fallback: fetch all and sort client-side if index missing
            guard allowServerFallback else { return }
            do {
                let source: FirestoreSource = forceRefresh ? .server : .default
                let snapshot = try await db.collection(AppConfig.bannersCollection).getDocuments(source: source)
                let loaded = snapshot.documents
                    .map { Banner(id: $0.documentID, data: $0.data()) }
                    .sorted { $0.sortOrder != $1.sortOrder ? $0.sortOrder < $1.sortOrder : $0.id < $1.id }
                await MainActor.run { self.banners = loaded }
            } catch {
                AppLogger.error(AppLogger.firebase, "fetchBannersAsync failed: \(error.localizedDescription)")
            }
        }
    }
    
    func fetchTrendingWallpapersAsync(forceRefresh: Bool = false) async {
        if !forceRefresh,
           !trendingWallpapers.isEmpty,
           WallpaperDiskCache.shared.isFresh(forKey: WallpaperDiskCache.trendingKey, maxAge: catalogCacheMaxAge) {
            print("📀 Fresh trending cache already in memory; skipped Firestore fetch")
            return
        }

        do {
            let snapshot: QuerySnapshot
            if forceRefresh {
                snapshot = try await db.collection(AppConfig.homeCollection)
                    .order(by: "views", descending: true)
                    .limit(to: 50)
                    .getDocuments(source: .server)
            } else {
                do {
                    let cached = try await db.collection(AppConfig.homeCollection)
                        .order(by: "views", descending: true)
                        .limit(to: 50)
                        .getDocuments(source: .cache)
                    if cached.documents.isEmpty {
                        snapshot = try await db.collection(AppConfig.homeCollection)
                            .order(by: "views", descending: true)
                            .limit(to: 50)
                            .getDocuments(source: .server)
                    } else {
                        snapshot = cached
                    }
                } catch {
                    snapshot = try await db.collection(AppConfig.homeCollection)
                        .order(by: "views", descending: true)
                        .limit(to: 50)
                        .getDocuments(source: .server)
                }
            }

            let loaded = snapshot.documents.map { Wallpaper(id: $0.documentID, data: $0.data()) }
            await MainActor.run { self.trendingWallpapers = loaded }

            if !loaded.isEmpty {
                WallpaperDiskCache.shared.save(loaded, forKey: WallpaperDiskCache.trendingKey)
            }
        } catch {
            AppLogger.error(AppLogger.firebase, "fetchTrendingWallpapersAsync failed: \(error.localizedDescription)")
        }
    }
    
    private func fetchWallpapers(completion: @escaping () -> Void = {}) {
        db.collection(AppConfig.homeCollection)
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                if let error = error {
                    AppLogger.error(AppLogger.firebase, "fetchWallpapers failed: \(error.localizedDescription)")
                    DispatchQueue.main.async { completion() }
                    return
                }

                DispatchQueue.main.async {
                    self.wallpapers = snapshot?.documents.map { doc in
                        Wallpaper(id: doc.documentID, data: doc.data())
                    } ?? []

                    completion()
                }
            }
    }
    
    func fetchBanners(forceRefresh: Bool = false, completion: @escaping () -> Void = {}) {
        Task {
            await fetchBannersAsync(forceRefresh: forceRefresh)
            await MainActor.run { completion() }
        }
    }
    
    func fetchCategories() {
        guard categories.isEmpty else { return }

        Task {
            do {
                let snapshot: QuerySnapshot
                do {
                    let cached = try await db.collection(AppConfig.categoriesCollection)
                        .getDocuments(source: .cache)
                    if cached.documents.isEmpty {
                        snapshot = try await db.collection(AppConfig.categoriesCollection)
                            .getDocuments(source: .server)
                    } else {
                        snapshot = cached
                    }
                } catch {
                    snapshot = try await db.collection(AppConfig.categoriesCollection)
                        .getDocuments(source: .server)
                }

                let loaded = snapshot.documents.map { Category(id: $0.documentID, data: $0.data()) }
                await MainActor.run {
                    guard self.categories.isEmpty else { return }
                    self.categories = loaded
                }
            } catch {
                AppLogger.error(AppLogger.firebase, "fetchCategories failed: \(error.localizedDescription)")
            }
        }
    }
    
    func fetchTrendingWallpapers(limit: Int = 50, completion: @escaping () -> Void = {}) {
        db.collection(AppConfig.homeCollection)
            .order(by: "views", descending: true)
            .limit(to: limit)
            .getDocuments { snapshot, error in
                if let error = error {
                    AppLogger.error(AppLogger.firebase, "fetchTrendingWallpapers failed: \(error.localizedDescription)")
                    DispatchQueue.main.async { completion() }
                    return
                }

                DispatchQueue.main.async {
                    self.trendingWallpapers = snapshot?.documents.map { doc in
                        Wallpaper(id: doc.documentID, data: doc.data())
                    } ?? []
                    completion()
                }
            }
    }
    
    /// Fetches a specific wallpaper by ID from a given collection.
    /// Tries the local Firestore cache first for instant response, then falls back to server.
    func fetchWallpaperById(_ id: String, collection: String) async throws -> Wallpaper {
        let ref = db.collection(collection).document(id)

        // Try cache first — instant if the document was fetched before
        if let cached = try? await ref.getDocument(source: .cache),
           cached.exists,
           let data = cached.data() {
            return Wallpaper(id: cached.documentID, data: data)
        }

        // Cache miss — fetch from server
        let document = try await ref.getDocument(source: .server)

        guard document.exists, let data = document.data() else {
            throw NSError(
                domain: "FirebaseManager",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: "Wallpaper not found in \(collection)"]
            )
        }

        return Wallpaper(id: document.documentID, data: data)
    }

    func loadPaywallBanners() {
        guard !isLoadingPaywallBanners else { return }
        let lastRefresh = UserDefaults.standard.object(forKey: paywallBannerRefreshKey) as? Date
        if !paywallBanners.isEmpty,
           let lastRefresh,
           Date().timeIntervalSince(lastRefresh) < 24 * 60 * 60 {
            return
        }
        isLoadingPaywallBanners = true

        Task {
            defer { isLoadingPaywallBanners = false }

            let primaryCollection = db.collection(AppConfig.paywallCollection)
            let snapshot: QuerySnapshot
            var loadedCollection = AppConfig.paywallCollection
            do {
                let primarySnapshot = try await primaryCollection.getDocuments(source: .server)
                if primarySnapshot.documents.isEmpty {
                    let legacyCollection = db.collection(AppConfig.legacyPaywallCollection)
                    let legacySnapshot = try await legacyCollection.getDocuments(source: .server)
                    snapshot = legacySnapshot
                    loadedCollection = AppConfig.legacyPaywallCollection
                } else {
                    snapshot = primarySnapshot
                }
            } catch {
                do {
                    snapshot = try await primaryCollection.getDocuments(source: .cache)
                } catch {
                    AppLogger.error(AppLogger.firebase, "loadPaywallBanners failed: \(error.localizedDescription)")
                    return
                }
            }

            var missingURLFieldCount = 0
            var invalidURLCount = 0
            let urls = snapshot.documents
                .compactMap { document -> (url: String, order: Int)? in
                    let data = document.data()
                    guard let rawURL = (data["wallpaperUrl"] as? String)
                        ?? (data["wallpaperURL"] as? String)
                        ?? (data["imageUrl"] as? String) else {
                        missingURLFieldCount += 1
                        return nil
                    }
                    let url = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard let parsed = URL(string: url),
                          let scheme = parsed.scheme?.lowercased(),
                          scheme == "https" || scheme == "http" else {
                        invalidURLCount += 1
                        return nil
                    }
                    let order = (data["sortOrder"] as? Int)
                        ?? (data["sortOrder"] as? Int64).map(Int.init)
                        ?? Int.max
                    return (url, order)
                }
                .sorted { lhs, rhs in
                    lhs.order == rhs.order ? lhs.url < rhs.url : lhs.order < rhs.order
                }
                .map(\.url)
            let documentCount = snapshot.documents.count
            let missingFieldCount = missingURLFieldCount
            let malformedURLCount = invalidURLCount
            let sourceCollection = loadedCollection

            await MainActor.run {
                if !urls.isEmpty {
                    self.paywallBanners = urls
                    UserDefaults.standard.set(urls, forKey: self.paywallBannerCacheKey)
                    UserDefaults.standard.set(Date(), forKey: self.paywallBannerRefreshKey)
                }
                let projectID = FirebaseApp.app()?.options.projectID ?? "unknown-project"
                print(
                    "🖼️ PaywallBanners: \(documentCount) documents, "
                    + "\(urls.count) valid URLs, \(missingFieldCount) missing URL fields, "
                    + "\(malformedURLCount) invalid URLs from \(projectID)/(default)/\(sourceCollection)"
                )
            }
        }
    }

    /// Ensures home/trending catalog is loading so Search, facets, and grids have data.
    func ensureCatalogLoaded() {
        if wallpapers.isEmpty && trendingWallpapers.isEmpty {
            fetchHomeData()
        } else if tags.isEmpty || colors.isEmpty {
            rebuildFacetsFromLoadedWallpapers()
        }
    }

    var catalogWallpapers: [Wallpaper] {
        var seen = Set<String>()
        return (wallpapers + trendingWallpapers).filter { seen.insert($0.id).inserted }
    }

    /// Merges a lightweight local copy (favorites / recently viewed) with the in-memory Firestore pool.
    func resolvedWallpaper(matching wallpaper: Wallpaper) -> Wallpaper {
        guard !wallpaper.id.isEmpty else { return wallpaper }
        let pool = wallpapers + trendingWallpapers
        guard let full = pool.first(where: { $0.id == wallpaper.id }) else { return wallpaper }
        return full
    }

    // MARK: - Search

    /// In-memory search over already-loaded home + trending wallpapers (no extra Firestore reads).
    func searchWallpapers(query: String) -> [Wallpaper] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        var pool = wallpapers
        for w in trendingWallpapers where !pool.contains(where: { $0.id == w.id }) {
            pool.append(w)
        }
        return pool.filter { $0.matchesSearchQuery(q) }
    }

    /// Returns locally cached wallpapers whose colors fall in the same visible
    /// 12-bit RGB bucket. This avoids presenting nearly identical swatches such
    /// as 0xFF000001 and 0xFF000002 as separate filters.
    func wallpapers(matchingColorBucket color: String) -> [Wallpaper] {
        guard let targetBucket = colorBucketKey(color) else { return [] }
        return catalogWallpapers.filter { wallpaper in
            wallpaper.colors.contains { colorBucketKey($0) == targetBucket }
        }
    }

    func fetchTags(completion: @escaping () -> Void = {}) {
        rebuildFacetsFromLoadedWallpapers()
        completion()
    }

    func fetchColors(completion: @escaping () -> Void = {}) {
        rebuildFacetsFromLoadedWallpapers()
        completion()
    }

    func mergeWallpapersForFacets(_ loaded: [Wallpaper]) {
        guard !loaded.isEmpty else { return }
        var seen = Set(wallpapers.map(\.id))
        var merged = wallpapers
        for wallpaper in loaded where seen.insert(wallpaper.id).inserted {
            merged.append(wallpaper)
        }
        wallpapers = merged
        rebuildFacetsFromLoadedWallpapers()
    }

    func rebuildFacetsFromLoadedWallpapers() {
        var tagFacets: [String: (name: String, count: Int)] = [:]
        var colorFacets: [String: (name: String, count: Int)] = [:]
        var pool = wallpapers
        for w in trendingWallpapers where !pool.contains(where: { $0.id == w.id }) {
            pool.append(w)
        }
        for w in pool {
            var wallpaperTagKeys = Set<String>()
            for rawTag in w.tags {
                let name = rawTag.trimmingCharacters(in: .whitespacesAndNewlines)
                let key = name.lowercased()
                guard !key.isEmpty, wallpaperTagKeys.insert(key).inserted else { continue }
                let existing = tagFacets[key]
                tagFacets[key] = (existing?.name ?? name, (existing?.count ?? 0) + 1)
            }

            var wallpaperColorKeys = Set<String>()
            for rawColor in w.colors {
                let canonical = rawColor.firestoreColorCanonical
                guard let key = colorBucketKey(canonical) else { continue }
                guard canonical.isFirestoreColorToken,
                      wallpaperColorKeys.insert(key).inserted else { continue }
                let existing = colorFacets[key]
                colorFacets[key] = (existing?.name ?? canonical, (existing?.count ?? 0) + 1)
            }
        }
        tags = tagFacets.values
            .map { Tag(name: $0.name, count: $0.count) }
            .sorted { $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count }
        colors = colorFacets.values
            .map { ColorItem(name: $0.name, count: $0.count) }
            .sorted { $0.count == $1.count ? $0.name < $1.name : $0.count > $1.count }
    }

    private func colorBucketKey(_ rawColor: String) -> String? {
        let hex = rawColor.firestoreColorRGBHex
        guard hex.count == 6, let rgb = UInt64(hex, radix: 16) else { return nil }
        let red = (rgb >> 16) & 0xFF
        let green = (rgb >> 8) & 0xFF
        let blue = rgb & 0xFF
        return String(format: "%01llX%01llX%01llX", red >> 4, green >> 4, blue >> 4)
    }

}
