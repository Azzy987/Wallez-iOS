import SwiftUI

struct SearchScreen: View {
    var onClose: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var themeManager: ThemeManager
    @StateObject private var firebaseManager = FirebaseManager.shared
    @State private var searchText = ""
    @FocusState private var isSearchFocused: Bool
    @State private var showFilteredScreen = false
    @State private var filteredData: (title: String, wallpapers: [Wallpaper], type: FilterContentType)?
    @State private var popularSearches: [LocalPopularSearch] = []
    @State private var popularSearchVisibleCount = 100

    private let horizontalInset: CGFloat = 20
    private let searchBatchSize = 100
    private let initialColorLimit = 100
    private static let popularSearchesKey = "wallez.localPopularSearches.v1"

    private var catalogReady: Bool {
        !firebaseManager.catalogWallpapers.isEmpty
    }

    private var browsePool: [Wallpaper] {
        firebaseManager.catalogWallpapers
    }

    private var recommendedWallpapers: [Wallpaper] {
        Array(browsePool.sorted { recommendationScore($0) > recommendationScore($1) }.prefix(12))
    }

    private var searchFilteredWallpapers: [Wallpaper] {
        guard !searchText.isEmpty else { return [] }
        return firebaseManager.searchWallpapers(query: searchText)
    }

    private var visiblePopularSearches: [LocalPopularSearch] {
        Array(popularSearches.prefix(popularSearchVisibleCount))
    }

    private var visibleColors: [ColorItem] {
        Array(firebaseManager.colors.prefix(initialColorLimit))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                WallezBackgroundView()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        searchBar

                        if !searchText.isEmpty {
                            searchResultsGrid
                        } else if !catalogReady {
                            searchLoadingPlaceholder
                        } else {
                            popularSearchesSection
                            colorsSection
                            recommendedSection
                        }
                    }
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
                .scrollContentBackground(.hidden)
            }
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showFilteredScreen) {
                if let data = filteredData {
                    NavigationStack {
                        FilteredWallpaperScreen(
                            title: data.title,
                            wallpapers: data.wallpapers,
                            contentType: data.type
                        )
                    }
                    .environment(\.appTheme, themeManager.theme)
                }
            }
            .onAppear(perform: prepareSearchData)
            .onChange(of: firebaseManager.wallpapers.count) { _ in
                if firebaseManager.tags.isEmpty {
                    firebaseManager.rebuildFacetsFromLoadedWallpapers()
                }
            }
            .onChange(of: firebaseManager.trendingWallpapers.count) { _ in
                if firebaseManager.tags.isEmpty {
                    firebaseManager.rebuildFacetsFromLoadedWallpapers()
                }
            }
            .onChange(of: showFilteredScreen) { newValue in
                if newValue {
                    isSearchFocused = false
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil,
                        from: nil,
                        for: nil
                    )
                }
            }
        }
        .environment(\.appTheme, theme)
    }

    private var searchLoadingPlaceholder: some View {
        VStack(spacing: 14) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: themeManager.accent.stops[1]))
            Text("Loading wallpapers…")
                .font(.poppins(15, weight: .medium))
                .foregroundStyle(theme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 48)
    }

    private func prepareSearchData() {
        firebaseManager.ensureCatalogLoaded()
        loadPopularSearches()
        showKeyboard()
    }

    private func closeAction() {
        if let onClose {
            onClose()
        } else {
            dismiss()
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(theme.onSurfaceVariant)

                ZStack(alignment: .leading) {
                    if searchText.isEmpty {
                        Text("Search wallpapers")
                            .font(.poppins(14, weight: .regular))
                            .foregroundStyle(theme.onSurfaceVariant)
                    }

                    TextField("", text: $searchText)
                        .font(.poppins(14, weight: .regular))
                        .focused($isSearchFocused)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .foregroundStyle(theme.onSurface)
                        .tint(themeManager.accent.stops[1])
                        .onSubmit {
                            recordPopularSearch(searchText)
                        }
                }

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(theme.onSurfaceVariant)
                            .frame(width: 30, height: 30)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 15)
            .frame(height: 46)
            .frame(maxWidth: .infinity)
            .glassPill(shape: Capsule())
            .wallezChromeStroke(in: Capsule())

            Button(action: closeAction) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.onSurface)
                    .frame(width: 46, height: 46)
                    .contentShape(Circle())
                    .background(Color.clear.wallezGlass(in: Circle(), shadow: 10))
                    .wallezChromeStroke(in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, horizontalInset)
    }

    private var searchResultsGrid: some View {
        Group {
            if searchFilteredWallpapers.isEmpty {
                Text("No results found")
                    .foregroundStyle(theme.onSurface)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 40)
            } else {
                PaginatedWallpaperGrid(
                    wallpapers: searchFilteredWallpapers,
                    isLoading: false,
                    hasReachedEnd: true,
                    onLoadMore: {}
                )
                .padding(.horizontal, horizontalInset - 4)
            }
        }
    }

    private var popularSearchesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            if visiblePopularSearches.isEmpty || popularSearches.count <= popularSearchVisibleCount {
                SearchSectionTitle(title: "Search History")
            } else {
                SectionHeader(title: "Search History") {
                    loadMorePopularSearches()
                }
            }

            if visiblePopularSearches.isEmpty {
                Text("Search a wallpaper name, style, color, or category to build your popular searches.")
                    .font(.poppins(13, weight: .medium))
                    .foregroundStyle(theme.onSurfaceVariant)
                    .lineLimit(2)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        Color.clear.wallezGlass(
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous),
                            shadow: 3
                        )
                    )
                    .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                searchHistoryScroll {
                    ForEach(visiblePopularSearches) { item in
                        Button {
                            searchText = item.query
                            recordPopularSearch(item.query)
                            let filtered = firebaseManager.searchWallpapers(query: item.query)
                            filteredData = (item.query, filtered, .wallpapers)
                            showFilteredScreen = true
                        } label: {
                            SearchHistoryPill(query: item.query)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if popularSearches.count > popularSearchVisibleCount {
                    SearchLoadMoreButton(
                        title: "Load more searches",
                        remainingCount: popularSearches.count - popularSearchVisibleCount,
                        action: loadMorePopularSearches
                    )
                }
            }
        }
        .padding(.horizontal, horizontalInset)
    }

    private var colorsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Colors") {
                navigateToFiltered(
                    title: "All Colors",
                    wallpapers: [],
                    contentType: .colors
                )
            }

            twoRowHorizontalScroll(rowHeight: 58) {
                ForEach(visibleColors) { colorItem in
                    Button {
                        filteredData = (
                            colorItem.name.firestoreColorCanonical,
                            firebaseManager.wallpapers(matchingColorBucket: colorItem.name),
                            .colors
                        )
                        showFilteredScreen = true
                    } label: {
                        SearchColorDot(hexColor: colorItem.name.firestoreColorRGBHex)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, horizontalInset)
    }

    private var recommendedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Recommended") {
                navigateToFiltered(
                    title: "Recommended",
                    wallpapers: recommendedWallpapers,
                    contentType: .wallpapers
                )
            }

            if recommendedWallpapers.isEmpty {
                Text("No recommendations yet")
                    .font(.poppins(14, weight: .medium))
                    .foregroundStyle(theme.onSurfaceVariant)
                    .padding(.leading, 4)
            } else {
                horizontalChipScroll {
                    ForEach(Array(recommendedWallpapers.enumerated()), id: \.element.id) { index, wallpaper in
                        SearchRecommendedCard(
                            wallpaper: wallpaper,
                            wallpapers: recommendedWallpapers,
                            currentIndex: index
                        )
                    }
                }
            }
        }
        .padding(.horizontal, horizontalInset)
    }

    private func horizontalChipScroll<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                content()
            }
            .padding(.vertical, 6)
            .padding(.leading, 2)
            .padding(.trailing, 4)
        }
        .modifier(HorizontalScrollClipDisabledModifier())
    }

    private func twoRowHorizontalScroll<Content: View>(
        rowHeight: CGFloat,
        @ViewBuilder content: () -> Content
    ) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHGrid(
                rows: [
                    GridItem(.fixed(rowHeight), spacing: 10),
                    GridItem(.fixed(rowHeight), spacing: 10)
                ],
                spacing: 10
            ) {
                content()
            }
            .padding(.vertical, 6)
            .padding(.leading, 2)
            .padding(.trailing, 4)
        }
        .frame(height: (rowHeight * 2) + 22)
        .modifier(HorizontalScrollClipDisabledModifier())
    }

    @ViewBuilder
    private func searchHistoryScroll<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if visiblePopularSearches.count <= 4 {
            horizontalChipScroll(content: content)
        } else {
            twoRowHorizontalScroll(rowHeight: 42, content: content)
        }
    }

    private func navigateToFiltered(
        title: String,
        wallpapers: [Wallpaper],
        contentType: FilterContentType
    ) {
        filteredData = (title, wallpapers, contentType)
        showFilteredScreen = true
    }

    private func showKeyboard() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                  let window = scene.windows.first(where: { $0.isKeyWindow }),
                  let textField = window.rootViewController?.view.findTextField() else {
                return
            }
            textField.becomeFirstResponder()
        }
    }

    private func recommendationScore(_ wallpaper: Wallpaper) -> Int {
        (wallpaper.downloads * 2) + wallpaper.views
    }

    private func loadMorePopularSearches() {
        popularSearchVisibleCount = min(popularSearches.count, popularSearchVisibleCount + searchBatchSize)
    }

    private func loadPopularSearches() {
        guard let data = UserDefaults.standard.data(forKey: Self.popularSearchesKey),
              let decoded = try? JSONDecoder().decode([LocalPopularSearch].self, from: data) else {
            popularSearches = []
            return
        }
        popularSearches = sortPopularSearches(decoded)
    }

    private func recordPopularSearch(_ rawQuery: String) {
        let query = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else { return }

        var updated = popularSearches
        if let index = updated.firstIndex(where: { $0.query.caseInsensitiveCompare(query) == .orderedSame }) {
            updated[index].count += 1
            updated[index].lastSearchedAt = Date()
        } else {
            updated.append(LocalPopularSearch(query: query, count: 1, lastSearchedAt: Date()))
        }

        popularSearches = Array(sortPopularSearches(updated).prefix(300))
        if let data = try? JSONEncoder().encode(popularSearches) {
            UserDefaults.standard.set(data, forKey: Self.popularSearchesKey)
        }
    }

    private func sortPopularSearches(_ searches: [LocalPopularSearch]) -> [LocalPopularSearch] {
        searches.sorted {
            if $0.count == $1.count {
                return $0.lastSearchedAt > $1.lastSearchedAt
            }
            return $0.count > $1.count
        }
    }
}

struct LocalPopularSearch: Identifiable, Codable, Equatable {
    var id: String { query.lowercased() }
    let query: String
    var count: Int
    var lastSearchedAt: Date
}

extension UIView {
    func findTextField() -> UITextField? {
        if let textField = self as? UITextField {
            return textField
        }

        for subview in subviews {
            if let textField = subview.findTextField() {
                return textField
            }
        }
        return nil
    }
}

struct TagButton: View {
    let tag: String
    @Environment(\.appTheme) var theme

    var body: some View {
        Text(tag)
            .font(.poppins(14, weight: .medium))
            .foregroundStyle(theme.onSurface)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .glassPill(shape: Capsule())
            .wallezChromeStroke(in: Capsule())
    }
}

struct SearchHistoryPill: View {
    let query: String
    @Environment(\.appTheme) private var theme

    var body: some View {
        Text(query)
            .font(.poppins(14, weight: .medium))
            .foregroundStyle(theme.onSurface)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.clear.wallezGlass(in: Capsule(), shadow: 3))
            .wallezChromeStroke(in: Capsule())
    }
}

struct SearchColorDot: View {
    let hexColor: String
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: hexColor))
                .frame(width: 34, height: 34)
                .overlay(
                    Circle()
                        .stroke(Color.white.opacity(colorScheme == .dark ? 0.35 : 0.22), lineWidth: 1.5)
                )
                .shadow(color: Color(hex: hexColor).opacity(0.18), radius: 3, y: 1)
        }
        .frame(width: 52, height: 52)
        .background(
            Color.clear.wallezGlass(
                in: RoundedRectangle(cornerRadius: 18, style: .continuous),
                shadow: 3
            )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(theme.onSurface.opacity(colorScheme == .dark ? 0.14 : 0.09), lineWidth: 1)
        )
    }
}

struct SearchLoadMoreButton: View {
    let title: String
    let remainingCount: Int
    let action: () -> Void
    @Environment(\.appTheme) private var theme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.poppins(13, weight: .semibold))
                Text("\(remainingCount)")
                    .font(.poppins(12, weight: .bold))
                    .monospacedDigit()
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(theme.onSurface.opacity(0.10)))
                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .bold))
            }
            .foregroundStyle(theme.onSurface)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                Color.clear.wallezGlass(
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous),
                    shadow: 8
                )
            )
            .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

struct SearchSectionTitle: View {
    let title: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(title)
            .font(.system(size: 20, weight: .bold))
            .wallezHeaderTitle(colorScheme: colorScheme)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SearchRecommendedCard: View {
    let wallpaper: Wallpaper
    let wallpapers: [Wallpaper]
    let currentIndex: Int
    @Environment(\.appTheme) private var theme

    private let cardWidth: CGFloat = 100
    private let imageHeight: CGFloat = 131

    var body: some View {
        Button {
            WallpaperDetailCoordinator.shared.present(
                wallpaper: wallpaper,
                wallpapers: wallpapers,
                currentIndex: currentIndex
            )
        } label: {
            CachedAsyncImage(url: URL(string: wallpaper.thumbnail.isEmpty ? wallpaper.imageUrl : wallpaper.thumbnail)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .empty:
                    theme.surfaceVariant
                        .overlay(ProgressView().tint(theme.primary))
                default:
                    theme.surfaceVariant
                        .overlay(
                            Image(systemName: "photo")
                                .font(.title3)
                                .foregroundStyle(theme.onSurfaceVariant)
                        )
                }
            }
            .frame(width: cardWidth, height: imageHeight)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                if wallpaper.requiresPro {
                    ProLockOverlay()
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .frame(width: cardWidth, height: imageHeight)
        }
        .buttonStyle(.plain)
    }
}

private struct HorizontalScrollClipDisabledModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.scrollClipDisabled()
        } else {
            content
        }
    }
}
