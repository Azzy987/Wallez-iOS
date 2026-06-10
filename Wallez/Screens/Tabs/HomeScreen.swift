import SwiftUI
import FirebaseFirestore

enum HomeSortOption: String, CaseIterable {
    case freshDrops = "Fresh Drops"
    case hottestViews = "Hottest Views"
    case mostLoved = "Most Loved"

    var firebaseField: String {
        switch self {
        case .freshDrops: return "timestamp"
        case .hottestViews: return "views"
        case .mostLoved: return "downloads"
        }
    }

    /// Legacy S26 app used "Release Date" (`launchYear`); Wallez docs use `timestamp`.
    static func resolved(from savedRaw: String?) -> HomeSortOption {
        guard let savedRaw, savedRaw != "Release Date" else { return .freshDrops }
        return HomeSortOption(rawValue: savedRaw) ?? .freshDrops
    }
}

struct HomeScreen: View {
    var onSearch: () -> Void = {}
    var onSettings: () -> Void = {}
    var onPremium: () -> Void = {}
    var onDrawer: () -> Void = {}
    var onRecentlyViewed: () -> Void = {}
    var onSwitchTab: (Int) -> Void = { _ in }

    @EnvironmentObject private var firebaseManager: FirebaseManager
    @StateObject private var homeScreenState = HomeScreenState.shared
    @Environment(\.appTheme) private var theme
    @Environment(\.wallpaperHeroNamespace) private var wallpaperHeroNamespace
    @StateObject private var themeManager = ThemeManager.shared
    @State private var cards: [CarouselCard] = []
    @StateObject private var paginator: FirestorePaginator
    @State private var hasLoaded = false
    @StateObject private var scrollViewHelper = ScrollViewHelper()
    @StateObject private var scrollToTopNotifier = ScrollToTopNotifier.shared
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastType: ToastView.ToastType = .info
    @State private var currentIndex = 0 // Start at first banner
    @State private var autoScrollTimer: Timer?
    @State private var isDraggingBanner = false
    @State private var homeFeedSelection: HomeFeedSelection = .builtIn(.all)
    @State private var filterRevision = 0
    @Namespace private var pillNamespace
    
    // Sort related states
    @State private var selectedSort: HomeSortOption = .freshDrops
    @State private var isLoadingWallpapers = false
    @State private var isScreenActive = false

    // Task handles for cancellation on navigation away
    @State private var loadTask: Task<Void, Never>?
    @State private var diskCacheSaved = false
    @State private var widgetsSeeded = false
    @State private var topSafeAreaInset: CGFloat = 0
    
    init(
        onSearch: @escaping () -> Void = {},
        onSettings: @escaping () -> Void = {},
        onPremium: @escaping () -> Void = {},
        onDrawer: @escaping () -> Void = {},
        onRecentlyViewed: @escaping () -> Void = {},
        onSwitchTab: @escaping (Int) -> Void = { _ in }
    ) {
        self.onSearch = onSearch
        self.onSettings = onSettings
        self.onPremium = onPremium
        self.onDrawer = onDrawer
        self.onRecentlyViewed = onRecentlyViewed
        self.onSwitchTab = onSwitchTab

        let sortOption = HomeSortOption.resolved(
            from: UserDefaults.standard.string(forKey: "HomeSortPreference")
        )
        if UserDefaults.standard.string(forKey: "HomeSortPreference") == "Release Date" {
            UserDefaults.standard.set(HomeSortOption.freshDrops.rawValue, forKey: "HomeSortPreference")
        }

        let query = FirebaseManager.shared.db.collection(AppConfig.homeCollection)
            .order(by: sortOption.firebaseField, descending: true)
        _paginator = StateObject(wrappedValue: FirestorePaginator(baseQuery: query))

        _selectedSort = State(initialValue: sortOption)
    }
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollViewReader { scrollProxy in
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 16) {
                        homeHeroSection
                            .id("homeTop")
                        homeFilterPills
                        wallpaperSection
                    }
                    .padding(.bottom, 110)
                    .background(
                        ScrollOffsetObserver { offset in
                            TabBarVisibilityManager.shared.updateScrollOffset(offset)
                            withAnimation {
                                scrollViewHelper.showScrollToTop = offset < -500
                            }
                        }
                    )
                }
                .ignoresSafeArea(.container, edges: .top)
                .refreshable {
                    await refreshHomeData()
                }
                .onChange(of: scrollToTopNotifier.trigger) { _ in
                    withAnimation(.easeInOut(duration: 0.4)) {
                        scrollProxy.scrollTo("homeTop", anchor: .top)
                    }
                }
            }

            if scrollViewHelper.showScrollToTop {
                ScrollToTopFloatingButton()
                    .padding(.trailing, 20)
                    .padding(.bottom, 30)
                    .transition(.scale.combined(with: .opacity))
            }

            overlayContent
        }
        .sheet(isPresented: $homeScreenState.showSortSheet) {
            sortBottomSheet
        }
        .onChange(of: homeFeedSelection) { selection in
            handleFeedSelectionChange(selection)
        }
        .onAppear {
            isScreenActive = true
            if !hasLoaded {
                loadData()
            }
            startAutoScroll()
        }
        .onDisappear {
            isScreenActive = false
            stopAutoScroll()
            // Cancel in-flight load tasks when navigating away
            loadTask?.cancel()
            loadTask = nil
        }
        .onChange(of: paginator.wallpapers.count) { count in
            // Save to disk cache once when the first page of wallpapers arrives
            guard count > 0 else { return }
            firebaseManager.mergeWallpapersForFacets(paginator.wallpapers)
            if !diskCacheSaved {
                diskCacheSaved = true
                WallpaperDiskCache.shared.save(paginator.wallpapers, forKey: WallpaperDiskCache.homeKey)
            }
            if !widgetsSeeded {
                widgetsSeeded = true
                seedWidgetsFromHomeFeed()
            }
        }
        .onChange(of: paginator.isLoading) { loading in
            if !loading {
                isLoadingWallpapers = false
                firebaseManager.mergeWallpapersForFacets(paginator.wallpapers)
            }
        }
        .onChange(of: firebaseManager.wallpapers.count) { _ in
            firebaseManager.rebuildFacetsFromLoadedWallpapers()
            filterRevision += 1
        }
        .onChange(of: firebaseManager.trendingWallpapers.count) { _ in
            firebaseManager.rebuildFacetsFromLoadedWallpapers()
            filterRevision += 1
        }
        .onChange(of: firebaseManager.categories.count) { _ in
            firebaseManager.rebuildFacetsFromLoadedWallpapers()
            filterRevision += 1
        }
        .onChange(of: firebaseManager.tags.count) { _ in
            filterRevision += 1
        }
        .background {
            GeometryReader { geo in
                Color.clear.preference(key: TopSafeAreaInsetKey.self, value: geo.safeAreaInsets.top)
            }
        }
        .onPreferenceChange(TopSafeAreaInsetKey.self) { topSafeAreaInset = $0 }
    }

    private var statusBarTopInset: CGFloat {
        // Prefer the live key-window inset (always correct under the status bar),
        // falling back to the measured layout inset.
        let live = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)?
            .safeAreaInsets.top ?? 0
        return live > 0 ? live : topSafeAreaInset
    }

    private var heroBannerHeight: CGFloat { 260 + statusBarTopInset }

    @MainActor
    private func seedWidgetsFromHomeFeed() {
        guard !paginator.wallpapers.isEmpty else { return }
        ChronoManager.syncWallOfDay(with: paginator.wallpapers[0])
        ChronoManager.syncDiscoverCarousel(with: Array(paginator.wallpapers.prefix(12)))
    }

    private var homeHeroSection: some View {
        ZStack(alignment: .top) {
            heroBannerContent
                .frame(maxWidth: .infinity)
                .frame(height: heroBannerHeight)
                .clipped()

            LinearGradient(
                colors: [.black.opacity(0.45), .clear, .clear, .black.opacity(0.55)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: heroBannerHeight)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                WallezAppTopBar(
                    overlayStyle: true,
                    onDrawer: onDrawer,
                    onRecentlyViewed: onRecentlyViewed,
                    onSearch: onSearch
                )
                .padding(.top, statusBarTopInset + 6)
                .padding(.horizontal, 4)
                .background(Color.black.opacity(0.001))
                .zIndex(2)

                Spacer()
                    .allowsHitTesting(false)

                if !cards.isEmpty {
                    VStack(spacing: 8) {
                        if let currentCard = cards[safe: currentIndex], !currentCard.name.isEmpty {
                            Text(currentCard.name)
                                .font(.poppins(22, weight: .bold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .shadow(color: .black.opacity(0.4), radius: 6, y: 2)
                        }

                        HStack(spacing: 6) {
                            ForEach(0..<cards.count, id: \.self) { index in
                                let isActive = index == currentIndex
                                Capsule()
                                    .fill(isActive ? Color.white : Color.white.opacity(0.35))
                                    .frame(width: isActive ? 18 : 6, height: 6)
                                    .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentIndex)
                            }
                        }
                    }
                    .padding(.bottom, 16)
                }
            }
            .frame(height: heroBannerHeight)
        }
        .frame(height: heroBannerHeight)
    }

    @ViewBuilder
    private var heroBannerContent: some View {
        if cards.isEmpty {
            theme.surfaceVariant
        } else {
            TabView(selection: $currentIndex) {
                ForEach(Array(cards.enumerated()), id: \.offset) { index, card in
                    heroBannerImage(for: card, at: index)
                        .tag(index)
                        .onTapGesture {
                            if !isDraggingBanner {
                                handleBannerTap(card: card)
                            }
                        }
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
        }
    }

    @ViewBuilder
    private func heroBannerImage(for card: CarouselCard, at index: Int) -> some View {
        CachedAsyncImage(url: URL(string: card.imageUrl)) { phase in
            switch phase {
            case .success(let image):
                image.resizable().aspectRatio(contentMode: .fill)
            case .empty:
                theme.surfaceVariant
                    .overlay(ProgressView().tint(theme.primary))
            default:
                theme.surfaceVariant
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .if(index == currentIndex) { view in
            view.wallpaperHeroMatched(
                id: bannerHeroWallpaperID(for: card),
                namespace: wallpaperHeroNamespace,
                sourceID: bannerHeroSourceID(for: card)
            )
        }
    }

    private var dynamicFilterChips: [HomeFeedChip] {
        let maxDynamicChips = 7 // 7 dynamic + All/Trending/Popular = 10 total pills.
        var chips: [HomeFeedChip] = []
        // Case-insensitive de-dupe so a tag ("anime") and a category ("Anime")
        // never appear twice in the row.
        var seen = Set<String>()
        func key(_ name: String) -> String {
            name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }

        // Curated categories first so they are visible on initial Home load.
        var categoryCount = 0
        for category in firebaseManager.categories
            .filter({ !$0.isBrand })
            .sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let k = key(category.name)
            guard !k.isEmpty, seen.insert(k).inserted else { continue }
            chips.append(.category(category))
            categoryCount += 1
            if categoryCount >= 5 || chips.count >= maxDynamicChips { break }
        }

        // Popular tags after categories.
        var tagCount = 0
        for tag in firebaseManager.tags.sorted(by: { $0.count > $1.count }) {
            guard chips.count < maxDynamicChips else { break }
            let k = key(tag.name)
            guard !k.isEmpty, seen.insert(k).inserted else { continue }
            chips.append(.tag(tag.name))
            tagCount += 1
        }

        return chips
    }

    private var homeFilterPills: some View {
        HomeFeedFilterPills(
            selection: $homeFeedSelection,
            dynamicChips: dynamicFilterChips,
            namespace: pillNamespace
        )
        .id(filterRevision)
    }

    @ViewBuilder
    private var bannerSection: some View {
        if !cards.isEmpty {
            VStack(spacing: 10) {
                bannerCarousel
                    .frame(height: 200)

                HStack(spacing: 6) {
                    ForEach(0..<cards.count, id: \.self) { index in
                        let isActive = index == currentIndex
                        Capsule()
                            .fill(isActive ? theme.primary : theme.onSurface.opacity(0.25))
                            .frame(width: isActive ? 18 : 6, height: 6)
                            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: currentIndex)
                    }
                }
            }
            .padding(.top, 20)
            .padding(.bottom, 4)
        }
    }
    
    @ViewBuilder
    private var bannerCarousel: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                bannerHStack
            }
            .clipped()
            .simultaneousGesture(
                DragGesture(minimumDistance: 20)
                    .onChanged { value in
                        // Only handle horizontal swipes when horizontal movement is significantly more than vertical
                        let horizontalDistance = abs(value.translation.width)
                        let verticalDistance = abs(value.translation.height)

                        // Only trigger banner drag if horizontal movement is at least 2x vertical movement
                        if horizontalDistance > verticalDistance * 2 && horizontalDistance > 30 {
                            isDraggingBanner = true
                            BannerDragState.shared.isDragging = true
                            stopAutoScroll()
                        }
                    }
                    .onEnded { value in
                        let horizontalDistance = abs(value.translation.width)
                        let verticalDistance = abs(value.translation.height)

                        // Only handle horizontal swipes when clearly horizontal
                        if horizontalDistance > verticalDistance * 2 && horizontalDistance > 30 {
                            let scrollThreshold: CGFloat = 50

                            if abs(value.translation.width) > scrollThreshold {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    if value.translation.width > 0 {
                                        // Swiped right - go to previous banner
                                        currentIndex = max(0, currentIndex - 1)
                                    } else {
                                    // Swiped left - go to next banner
                                    currentIndex = min(cards.count - 1, currentIndex + 1)
                                }

                                // Scroll to the new index
                                proxy.scrollTo(currentIndex, anchor: UnitPoint.center)
                            }
                            }
                        }

                        // Reset dragging state after a short delay to prevent tap
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            isDraggingBanner = false
                            BannerDragState.shared.isDragging = false
                        }

                        // Resume auto-scroll after manual interaction
                        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                            startAutoScroll() // guards isScreenActive internally
                        }
                    }
            )
            .onAppear {
                // Start from the current index
                if !cards.isEmpty {
                    proxy.scrollTo(currentIndex, anchor: UnitPoint.center)
                }
            }
            .onChange(of: currentIndex) { newIndex in
                withAnimation(.easeInOut(duration: 0.5)) {
                    proxy.scrollTo(newIndex, anchor: UnitPoint.center)
                }
            }
        }
    }
    
    @ViewBuilder
    private var bannerHStack: some View {
        LazyHStack(spacing: 12) {
            ForEach(Array(cards.enumerated()), id: \.offset) { index, card in
                bannerButton(for: card, at: index)
            }
        }
        .padding(.horizontal, 12)
    }

    @ViewBuilder
    private func bannerButton(for card: CarouselCard, at index: Int) -> some View {
        bannerImageView(for: card)
            .onTapGesture {
                if !isDraggingBanner {
                    handleBannerTap(card: card)
                }
            }
            .id(index)
    }

    @ViewBuilder
    private func bannerImageView(for card: CarouselCard) -> some View {
        let cardWidth = UIScreen.main.bounds.width - 32
        let cornerRadius: CGFloat = 24

        ZStack(alignment: .bottom) {
            GeometryReader { geo in
                CachedAsyncImage(url: URL(string: card.imageUrl)) { phase in
                    switch phase {
                    case .empty:
                        Rectangle()
                            .fill(theme.surfaceVariant)
                            .overlay(ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: theme.primary))
                                .scaleEffect(0.8))
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    case .failure:
                        Rectangle()
                            .fill(theme.surfaceVariant)
                            .overlay(Image(systemName: "photo")
                                .font(.title)
                                .foregroundColor(theme.onSurfaceVariant))
                    @unknown default:
                        EmptyView()
                    }
                }
            }

            if !card.name.isEmpty {
                Text(card.name.uppercased())
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(theme.onSurface)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 12)
                    .background(theme.surface.opacity(0.85))
                    .clipShape(NameStripShape(radius: cornerRadius))
            }
        }
        .frame(width: cardWidth, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .if(card.id == cards[safe: currentIndex]?.id) { view in
            view.wallpaperHeroMatched(
                id: bannerHeroWallpaperID(for: card),
                namespace: wallpaperHeroNamespace,
                sourceID: bannerHeroSourceID(for: card)
            )
        }
    }
    
    @ViewBuilder
    private var wallpaperSection: some View {
        if isLoadingWallpapers {
            loadingView
        } else if !paginator.wallpapers.isEmpty {
            PaginatedWallpaperGrid(
                wallpapers: paginator.wallpapers,
                isLoading: paginator.isLoading,
                hasReachedEnd: paginator.hasReachedEnd,
                onLoadMore: { paginator.loadMoreWallpapers() },
                cardStyle: .editorial
            )
            .environmentObject(FavoritesManager.shared)
        } else if hasLoaded && !paginator.isLoading {
            emptyWallpapersView
        }
    }

    private var emptyWallpapersView: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.slash")
                .font(.system(size: 40))
                .foregroundColor(theme.onSurfaceVariant)
            Text("Couldn't load wallpapers")
                .font(.subheadline)
                .foregroundColor(theme.onSurfaceVariant)
            Button("Try Again") {
                hasLoaded = false
                loadData()
            }
            .foregroundColor(theme.primary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
    
    @ViewBuilder
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: theme.primary))
                .scaleEffect(1.2)
            
            Text("Loading wallpapers...")
                .font(.subheadline)
                .foregroundColor(theme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
    
    @ViewBuilder
    private var samsungWallpapersView: some View {
        VStack(spacing: 10) {
            HStack {
                Text("Latest Collections")
                    .font(.title3.bold())
                    .foregroundColor(theme.onSurface)
                Spacer()
                Text("\(paginator.wallpapers.count) items")
                    .font(.caption.weight(.medium))
                    .foregroundColor(theme.onSurfaceVariant)
            }
            .padding(.horizontal)
                                
            PaginatedWallpaperGrid(
                wallpapers: paginator.wallpapers,
                isLoading: paginator.isLoading,
                hasReachedEnd: paginator.hasReachedEnd,
                onLoadMore: {
                    paginator.loadMoreWallpapers()
                },
                cardStyle: .editorial
            )
                                .environmentObject(FavoritesManager.shared)
                                .frame(maxWidth: .infinity)
        }
    }
    

    
    private var scrollOffsetOverlay: some View {
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: ScrollViewOffsetKey.self,
                            value: proxy.frame(in: .named("scroll")).minY
                        )
                    }
            }
            
    @ViewBuilder
    private var overlayContent: some View {
            if showToast {
                ToastView(
                    message: toastMessage,
                    type: toastType,
                    isPresented: $showToast
                )
            }
        }
    
    private var sortBottomSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Text("Sort by")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(theme.onSurface)
                
                Spacer()
                
                Button("Done") {
                    homeScreenState.showSortSheet = false
                }
                .foregroundColor(theme.primary)
            }
            .padding()
            
            Divider()
            
            // Sort options
            ForEach(HomeSortOption.allCases, id: \.self) { option in
                Button(action: {
                    if selectedSort != option {
                        selectedSort = option
                        UserDefaults.standard.set(option.rawValue, forKey: "HomeSortPreference")
                        homeScreenState.showSortSheet = false
                        applySortAndReload()
                    }
                }) {
                    HStack {
                        Text(option.rawValue)
                            .foregroundColor(theme.onSurface)
                        
                        Spacer()
                        
                        if selectedSort == option {
                            Image(systemName: "checkmark")
                                .foregroundColor(theme.primary)
                        }
                    }
                    .padding()
                }
            }
        }
        .modifier(HomeSheetModifier())
    }
    
    private func loadData() {
        print("🏠 HomeScreen.loadData() started")
        let startTime = Date()
        
        // IMMEDIATE: Show hasLoaded to prevent multiple calls
        hasLoaded = true
        
        // Load banners asynchronously (non-blocking) — store handle for cancellation
        loadTask?.cancel()
        loadTask = Task {
            print("🎨 Fetching banners...")
            let bannerStart = Date()
            
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                firebaseManager.fetchBanners {
                    continuation.resume()
                }
            }
            
            await MainActor.run {
                self.cards = self.firebaseManager.banners.map { CarouselCard(from: $0) }
                print("✅ Banners loaded in \(Date().timeIntervalSince(bannerStart))s, count: \(self.cards.count)")
                
                // Set initial index
                if !self.cards.isEmpty {
                    self.currentIndex = 0
                    if self.cards.count > 1 && self.isScreenActive {
                        self.startAutoScroll()
                    }
                }
            }
        }
        
        firebaseManager.fetchCategories()
        if firebaseManager.tags.isEmpty {
            firebaseManager.fetchTags()
        }
        Task.detached(priority: .background) {
            await FirebaseManager.shared.fetchTrendingWallpapersAsync()
        }

        if isScreenActive {
            Task { @MainActor in
                isLoadingWallpapers = true
                paginator.loadInitialWallpapers()
            }
        }

        print("🎯 HomeScreen.loadData() setup complete in \(Date().timeIntervalSince(startTime))s")
    }

    @MainActor
    private func refreshHomeData() async {
        // Show loading state
        isLoadingWallpapers = true
        
        // Refresh banners
        await withCheckedContinuation { continuation in
            firebaseManager.fetchBanners(forceRefresh: true) {
                self.cards = self.firebaseManager.banners.map { CarouselCard(from: $0) }
                
                if !self.cards.isEmpty {
                    self.currentIndex = 0
                    if self.cards.count > 1 && self.isScreenActive {
                        self.startAutoScroll()
                    }
                }
                continuation.resume()
            }
        }
        
        // Refresh trending wallpapers and main wallpapers in parallel
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                await firebaseManager.fetchTrendingWallpapersAsync(forceRefresh: true)
            }
            group.addTask { @MainActor in
                paginator.loadInitialWallpapers()
            }
        }

        isLoadingWallpapers = false

        // Show success toast
        toastMessage = "Content refreshed"
        toastType = .info
        showToast = true
    }
    
    private func handleFeedSelectionChange(_ selection: HomeFeedSelection) {
        // Keep the manual sort in sync for built-in filters.
        if case .builtIn(let filter) = selection {
            let sort = filter.sortOption ?? .freshDrops
            selectedSort = sort
            UserDefaults.standard.set(sort.rawValue, forKey: "HomeSortPreference")
        }
        reloadFeed()
    }

    /// Builds the Firestore query for the current feed selection.
    /// All/Trending/Popular sort the whole library; tags and categories filter it.
    private func currentFeedQuery() -> Query {
        let base = FirebaseManager.shared.db.collection(AppConfig.homeCollection)
        switch homeFeedSelection {
        case .builtIn(let filter):
            let field = (filter.sortOption ?? .freshDrops).firebaseField
            return base.order(by: field, descending: true)
        case .tag(let name):
            return base
                .whereField("tags", arrayContains: name)
                .order(by: "timestamp", descending: true)
        case .category(let category):
            return base
                .whereField("primaryCategory", isEqualTo: category.name)
                .order(by: "timestamp", descending: true)
        }
    }

    private func reloadFeed() {
        isLoadingWallpapers = true

        // Scroll to top immediately so new results are visible.
        scrollToTopNotifier.scrollToTop()

        paginator.updateQuery(currentFeedQuery())
        paginator.loadInitialWallpapers()
    }

    private func applySortAndReload() {
        // The manual sort sheet maps to the matching built-in filter so the
        // pill row and feed stay consistent.
        let matching: HomeFeedFilter
        switch selectedSort {
        case .freshDrops: matching = .all
        case .hottestViews: matching = .trending
        case .mostLoved: matching = .popular
        }
        if homeFeedSelection == .builtIn(matching) {
            reloadFeed()
        } else {
            homeFeedSelection = .builtIn(matching) // triggers reloadFeed via onChange
        }
    }
    
    
    private func startAutoScroll() {
        guard isScreenActive, cards.count > 1 else { return }
        stopAutoScroll()

        autoScrollTimer = Timer.scheduledTimer(withTimeInterval: 6.0, repeats: true) { [self] _ in
            guard isScreenActive, !cards.isEmpty else { return }
            withAnimation(.easeInOut(duration: 0.8)) {
                currentIndex = (currentIndex + 1) % cards.count
            }
        }
    }
    
    private func stopAutoScroll() {
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
    }
    
    // MARK: - Banner Helper Functions
    
    private func handleBannerTap(card: CarouselCard) {
        stopAutoScroll()
        let sourceID = bannerHeroSourceID(for: card)
        // Banner doc ID usually matches wallpaper ID, but keep fallback checks robust.
        if let wallpaper = locallyCachedWallpaper(for: card) {
            WallpaperDetailCoordinator.shared.present(wallpaper: wallpaper, sourceID: sourceID)
            return
        }

        // Open immediately. Detail screen resolves the full document in the background.
        WallpaperDetailCoordinator.shared.present(wallpaper: createWallpaperFromBanner(card), sourceID: sourceID)
    }

    private func locallyCachedWallpaper(for card: CarouselCard) -> Wallpaper? {
        if let wallpaper = firebaseManager.wallpapers.first(where: { $0.id == card.wallpaperId }) {
            return wallpaper
        }
        return firebaseManager.wallpapers.first(where: { $0.id == card.id })
    }

    private func bannerHeroWallpaperID(for card: CarouselCard) -> String {
        locallyCachedWallpaper(for: card)?.id ?? bannerWallpaperID(for: card)
    }

    private func bannerHeroSourceID(for card: CarouselCard) -> String {
        "home-banner-\(card.id)"
    }

    private func bannerWallpaperID(for card: CarouselCard) -> String {
        card.wallpaperId.isEmpty ? card.id : card.wallpaperId
    }
    
    // Helper function to create Wallpaper from banner when direct match not found
    private func createWallpaperFromBanner(_ card: CarouselCard) -> Wallpaper {
        // Get banner name from banner data if available
        let bannerName = firebaseManager.banners.first(where: { $0.id == card.id })?.name ?? "Featured Wallpaper"
        
        // Create better wallpaper data structure from banner
        let wallpaperData: [String: Any] = [
            "wallpaperName": bannerName,
            "thumbnail": card.imageUrl,
            "imageUrl": card.imageUrl,
            "category": "Featured",
            "primaryCategory": "Featured",
            "tags": ["featured", "banner"],
            "colors": [],
            "timestamp": Timestamp(date: Date()),
            "dimensions": "Unknown",
            "size": "Unknown",
            "source": "Featured Collection",
            "downloads": 0,
            "views": 0,
            "exclusive": false
        ]
        
        return Wallpaper(id: bannerWallpaperID(for: card), data: wallpaperData)
    }

}



private struct TopSafeAreaInsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

// iOS 16+ compatibility modifier for sheet presentation
struct HomeSheetModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content
                .presentationDetents([.height(280)])
                .presentationDragIndicator(.visible)
        } else {
            content
        }
    }
}

// Custom ViewModifiers for iOS version compatibility
@available(iOS 17.0, *)
struct ScrollTargetLayoutModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.scrollTargetLayout()
    }
}

struct ScrollTargetLayoutFallbackModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
    }
}

struct ScrollTargetLayoutCompatModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.modifier(ScrollTargetLayoutModifier())
        } else {
            content.modifier(ScrollTargetLayoutFallbackModifier())
        }
    }
}

@available(iOS 17.0, *)
struct ScrollTargetBehaviorModifier: ViewModifier {
    func body(content: Content) -> some View {
        content.scrollTargetBehavior(.viewAligned)
    }
}

struct ScrollTargetBehaviorFallbackModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
    }
}
