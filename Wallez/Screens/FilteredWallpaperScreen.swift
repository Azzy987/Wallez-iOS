import SwiftUI

struct FilteredWallpaperScreen: View {
    let title: String
    let wallpapers: [Wallpaper]
    let contentType: FilterContentType
    
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @StateObject private var firebaseManager = FirebaseManager.shared
    @StateObject private var paginator: FirestorePaginator
    
    @State private var selectedWallpapers: (title: String, wallpapers: [Wallpaper])?
    @State private var showWallpapers = false
    
    @StateObject private var scrollViewHelper = ScrollViewHelper()
    @State private var showToast = false
    @State private var toastMessage = ""
    @State private var toastType: ToastView.ToastType = .info
    @State private var visibleColorCount = 100
    private let colorBatchSize = 100
    
    private let colorColumns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 5)
    private let wallpaperColumns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]
    
    init(title: String, wallpapers: [Wallpaper], contentType: FilterContentType) {
        self.title = title
        self.wallpapers = wallpapers
        self.contentType = contentType
        
        let query = FirebaseManager.shared.db.collection(AppConfig.homeCollection)
        switch contentType {
        case .wallpapers:
            _paginator = StateObject(wrappedValue: FirestorePaginator(
                baseQuery: query.whereField("categories", arrayContains: title)
            ))
        case .tags:
            _paginator = StateObject(wrappedValue: FirestorePaginator(
                baseQuery: query.whereField("tags", arrayContains: title)
            ))
        case .colors:
            if title.isFirestoreColorToken {
                _paginator = StateObject(wrappedValue: FirestorePaginator(
                    baseQuery: query.whereField("colors", arrayContains: title.firestoreColorCanonical)
                ))
            } else {
                _paginator = StateObject(wrappedValue: FirestorePaginator(
                    baseQuery: query.order(by: "timestamp", descending: true).limit(to: 1)
                ))
            }
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            ScrollViewReader { proxy in
                VStack(spacing: 0) {
                    header
                    
                    ScrollView {
                        switch contentType {
                        case .tags:
                            tagsFlow
                            
                        case .colors:
                            if title.isFirestoreColorToken {
                                PaginatedWallpaperGrid(
                                    wallpapers: wallpapers.isEmpty ? paginator.wallpapers : wallpapers,
                                    isLoading: wallpapers.isEmpty && paginator.isLoading,
                                    hasReachedEnd: wallpapers.isEmpty ? paginator.hasReachedEnd : true,
                                    onLoadMore: {
                                        if wallpapers.isEmpty { paginator.loadMoreWallpapers() }
                                    }
                                )
                            } else {
                                LazyVGrid(columns: colorColumns, spacing: 16) {
                                    ForEach(visibleColors) { colorItem in
                                        NavigationLink {
                                            FilteredWallpaperScreen(
                                                title: colorItem.name.firestoreColorCanonical,
                                                wallpapers: firebaseManager.wallpapers(
                                                    matchingColorBucket: colorItem.name
                                                ),
                                                contentType: .colors
                                            )
                                        } label: {
                                            SearchColorDot(hexColor: colorItem.name.firestoreColorRGBHex)
                                        }
                                    }
                                }
                                .padding()

                                if firebaseManager.colors.count > visibleColorCount {
                                    SearchLoadMoreButton(
                                        title: "Load more colors",
                                        remainingCount: firebaseManager.colors.count - visibleColorCount,
                                        action: loadMoreColors
                                    )
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 24)
                                }
                            }
                            
                        case .wallpapers:
                            // Show wallpapers grid
                            PaginatedWallpaperGrid(
                                wallpapers: paginator.wallpapers.isEmpty ? wallpapers : paginator.wallpapers,
                                isLoading: paginator.isLoading,
                                hasReachedEnd: paginator.hasReachedEnd,
                                onLoadMore: { paginator.loadMoreWallpapers() }
                            )
                        }
                    }
                }
                .onChange(of: scrollViewHelper.shouldScrollToTop) { newValue in
                    if newValue {
                        withAnimation(.spring()) {
                            proxy.scrollTo(wallpapers.first?.id, anchor: .top)
                        }
                        scrollViewHelper.shouldScrollToTop = false
                    }
                }
            }
            
            if scrollViewHelper.showScrollToTop {
                ScrollToTopButton {
                    scrollViewHelper.shouldScrollToTop = true
                }
                .padding(.trailing, 16)
                .padding(.bottom, 16)
            }
            
            if showToast {
                ToastView(
                    message: toastMessage,
                    type: toastType,
                    isPresented: $showToast
                )
            }
        }
        .background(WallezBackgroundView())
        .navigationBarHidden(true)
        .fullScreenCover(isPresented: $showWallpapers) {
            if let selected = selectedWallpapers {
                NavigationView {
                    FilteredWallpaperScreen(
                        title: selected.title,
                        wallpapers: selected.wallpapers,
                        contentType: .wallpapers
                    )
                }
                .navigationViewStyle(.stack)
            }
        }
        .onAppear {
            loadData()
        }
    }
    
    private func loadData() {
        switch contentType {
        case .tags:
            if firebaseManager.tags.isEmpty {
                firebaseManager.fetchTags()
            }
        case .colors:
            if title.isFirestoreColorToken {
                if wallpapers.isEmpty && paginator.wallpapers.isEmpty {
                    paginator.loadInitialWallpapers()
                }
            } else if firebaseManager.colors.isEmpty {
                firebaseManager.fetchColors()
            }
        case .wallpapers:
            if paginator.wallpapers.isEmpty {
                paginator.loadInitialWallpapers()
            }
        }
    }

    private var visibleColors: [ColorItem] {
        Array(firebaseManager.colors.prefix(visibleColorCount))
    }

    private func loadMoreColors() {
        visibleColorCount = min(firebaseManager.colors.count, visibleColorCount + colorBatchSize)
    }
    
    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(theme.onSurface)
                    .frame(width: 44, height: 44)
                    .glassPill(shape: Circle())
            }
            .buttonStyle(.plain)

            Text(title)
                .font(.poppins(20, weight: .bold))
                .foregroundColor(theme.onSurface)

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var tagsFlow: some View {
        let sortedTags = firebaseManager.tags.sorted { $0.count > $1.count }
        if #available(iOS 16.0, *) {
            FlowLayout(spacing: 10, verticalSpacing: 10) {
                ForEach(sortedTags) { tag in
                    NavigationLink {
                        let filtered = firebaseManager.wallpapers
                            .filter { $0.tags.contains(tag.name) }
                        FilteredWallpaperScreen(
                            title: tag.name,
                            wallpapers: filtered,
                            contentType: .wallpapers
                        )
                    } label: {
                        TagButton(tag: tag.name)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        } else {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 10)], spacing: 10) {
                ForEach(sortedTags) { tag in
                    NavigationLink {
                        let filtered = firebaseManager.wallpapers
                            .filter { $0.tags.contains(tag.name) }
                        FilteredWallpaperScreen(
                            title: tag.name,
                            wallpapers: filtered,
                            contentType: .wallpapers
                        )
                    } label: {
                        TagButton(tag: tag.name)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
        }
    }
    
    private var wallpapersGrid: some View {
        LazyVGrid(columns: wallpaperColumns, spacing: 16) {
            let displayedWallpapers = title == "Recommended" ?
                Array(wallpapers.prefix(28)) : wallpapers
            
            ForEach(displayedWallpapers) { wallpaper in
                NavigationLink {
                    WallpaperDetailDestination(wallpaper: wallpaper)
                        .navigationBarHidden(true)
                        .onDisappear {
                            // Reset search focus when returning
                            DispatchQueue.main.async {
                               // isSearchFocused = false
                            }
                        }
                } label: {
                    WallpaperCard(wallpaper: wallpaper)
                }
            }
        }
    }
    
    private var tagsGrid: some View {
        let sortedTags = firebaseManager.tags.sorted { $0.count > $1.count }
        return LazyVGrid(columns: wallpaperColumns, spacing: 12) {
            ForEach(sortedTags) { tag in
                NavigationLink {
                    let filtered = firebaseManager.wallpapers
                        .filter { $0.tags.contains(tag.name) }
                        .sorted { $0.timestamp > $1.timestamp }
                    
                    FilteredWallpaperScreen(
                        title: tag.name,
                        wallpapers: filtered,
                        contentType: .wallpapers
                    )
                } label: {
                    TagButton(tag: tag.name)
                }
            }
        }
    }
    
    private var colorsGrid: some View {
        let sortedColors = Array(firebaseManager.colors
            .sorted { $0.count > $1.count }
            .prefix(200))
        
        return LazyVGrid(columns: colorColumns, spacing: 12) {
            ForEach(sortedColors, id: \.id) { color in
                NavigationLink {
                    FilteredWallpaperScreen(
                        title: color.name.firestoreColorCanonical,
                        wallpapers: firebaseManager.wallpapers(matchingColorBucket: color.name),
                        contentType: .colors
                    )
                } label: {
                    SearchColorDot(hexColor: color.name.firestoreColorRGBHex)
                }
            }
        }
    }
    
    private var checkHomeCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "house.fill")
                .font(.system(size: 24))
            Text("Check Home")
                .font(.title3.bold())
            Text("For more amazing wallpapers")
                .font(.subheadline)
                .foregroundColor(theme.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(theme.surfaceVariant)
        .cornerRadius(16)
    }
    
}

struct EmptyStateView: View {
    @Environment(\.appTheme) private var theme
    
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "photo.on.rectangle.angled")
                .font(.system(size: 48))
            Text("No Wallpapers Available")
                .font(.title3)
                .fontWeight(.bold)
            Text("Check back later for new wallpapers")
                .font(.body)
                .multilineTextAlignment(.center)
        }
        .foregroundColor(theme.onSurface)
        .padding()
        .frame(maxHeight: .infinity)
        .background(theme.surfaceVariant)
        .cornerRadius(16)
        .padding()
    }
}

@available(iOS 16.0, *)
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var verticalSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var totalHeight: CGFloat = 0
        var rowWidth: CGFloat = 0
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if rowWidth + size.width > maxWidth && rowWidth > 0 {
                totalHeight += rowHeight + verticalSpacing
                rowWidth = size.width + spacing
                rowHeight = size.height
            } else {
                rowWidth += size.width + spacing
                rowHeight = max(rowHeight, size.height)
            }
        }
        totalHeight += rowHeight
        return CGSize(width: maxWidth == .infinity ? rowWidth : maxWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxX = bounds.maxX
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0

        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > maxX && x > bounds.minX {
                x = bounds.minX
                y += rowHeight + verticalSpacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

class FilteredWallpaperViewModel: ObservableObject {
    @Published var hasLoaded = false
}

// Create a separate view for filtered color wallpapers
struct FilteredColorWallpapersView: View {
    let color: String
    let wallpapers: [Wallpaper]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) var theme
    @State private var selectedWallpaper: Wallpaper?
    @State private var showWallpaperDetail = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Custom header
                HStack {
                    Button {
                        withAnimation(.none) {
                            dismiss()
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                    }
                    
                    Text("Color")
                        .font(.title3.bold())
                    
                    Spacer()
                }
                .foregroundColor(theme.onSurface)
                .padding()
                .background(theme.surface)
                
                ScrollView {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 16),
                        GridItem(.flexible(), spacing: 16)
                    ], spacing: 16) {
                        ForEach(wallpapers) { wallpaper in
                            Button {
                                selectedWallpaper = wallpaper
                                showWallpaperDetail = true
                            } label: {
                                WallpaperCard(wallpaper: wallpaper)
                            }
                        }
                    }
                    .padding()
                }
            }
            .background(theme.background)
            .navigationBarHidden(true)
            .fullScreenCover(isPresented: $showWallpaperDetail) {
                if let wallpaper = selectedWallpaper {
                    WallpaperDetailDestination(wallpaper: wallpaper)
                }
            }
            // Add this to enable swipe back gesture
            .interactiveDismissDisabled(false)
        }
        .navigationViewStyle(.stack)
    }
}
