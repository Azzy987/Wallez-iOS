import SwiftUI
import PhotosUI

enum SwipeDirection {
    case up, down
}

private struct EditWallpaperSheet: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct WallpaperDetailScreen: View {
    let wallpaper: Wallpaper
    @Binding var isPresented: Bool
    
    // Optional wallpaper list for swipe navigation
    let wallpapers: [Wallpaper]?
    let currentIndex: Int?
    var heroNamespace: Namespace.ID? = nil
    
    @State private var currentWallpaper: Wallpaper
    @State private var currentWallpaperIndex: Int
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appTheme) private var theme
    @StateObject private var favoritesManager = FavoritesManager.shared
    @StateObject private var adManager = AdManager.shared
    @StateObject private var viewCountManager = ViewCountManager.shared
    @StateObject private var toastManager = ToastManager.shared
    @StateObject private var userManager = UserManager.shared
    @State private var editSheet: EditWallpaperSheet?
    @State private var isOpeningDownloadSheet = false
    @State private var isDownloading = false
    @State private var isSharing = false
    @State private var isPreparing = false
    @State private var showPhotoAlert = false
    @State private var showPermissionAlert = false
    @State private var showDownloadOptions = false
    @State private var showPaywall = false
    @State private var isMainImageLoaded = false
    @State private var safeAreaTop: CGFloat = 0
    @State private var showPreview = false
    @State private var colorFilterToken: String?

    @State private var mainImage: UIImage?
    @State private var mainImageLoadID = UUID()
    @State private var isMainImageLoading = true
    @State private var isInfoExpanded = false
    @State private var calculatedMetadata: ImageMetadata?
    
    // YouTube Shorts-style swipe states
    @State private var dragOffset: CGFloat = 0
    @State private var nextWallpaper: Wallpaper?
    @State private var previousWallpaper: Wallpaper?
    @State private var nextWallpaperImage: UIImage?
    @State private var previousWallpaperImage: UIImage?
    @State private var isLoadingNextPreview = false
    @State private var isLoadingPreviousPreview = false
    @State private var nextPreviewTask: Task<Void, Never>?
    @State private var previousPreviewTask: Task<Void, Never>?
    @State private var showControls = true // Controls visibility state
    @State private var didStartOpeningWork = false
    
    // Initializer
    init(
        wallpaper: Wallpaper,
        isPresented: Binding<Bool>,
        wallpapers: [Wallpaper]? = nil,
        currentIndex: Int? = nil,
        heroNamespace: Namespace.ID? = nil
    ) {
        self.wallpaper = wallpaper
        self._isPresented = isPresented
        self.wallpapers = wallpapers
        self.currentIndex = currentIndex
        self.heroNamespace = heroNamespace
        self._currentWallpaper = State(initialValue: wallpaper)
        self._currentWallpaperIndex = State(initialValue: currentIndex ?? 0)
        
    }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.ignoresSafeArea()
                
                // YouTube Shorts-style layered wallpapers
                ZStack {
                    // Previous wallpaper (visible when swiping down)
                    if dragOffset > 0, let previousImage = previousWallpaperImage {
                        Image(uiImage: previousImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .offset(y: -geometry.size.height + dragOffset)
                            .clipped()
                    }
                    
                    // Current wallpaper
                    ZStack {
                        // Thumbnail layer while the full-resolution image warms up.
                        CachedAsyncImage(url: URL(string: currentWallpaper.thumbnail)) { phase in
                            switch phase {
                            case .empty:
                                Rectangle()
                                    .fill(Color.black)
                                    .overlay(
                                        ProgressView()
                                            .progressViewStyle(CircularProgressViewStyle(tint: Color.white))
                                    )
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .opacity(isMainImageLoaded ? 0 : 1)
                            case .failure:
                                Rectangle()
                                    .fill(Color.black)
                                    .overlay(
                                        Image(systemName: "photo")
                                            .font(.largeTitle)
                                            .foregroundColor(.white)
                                    )
                            @unknown default:
                                EmptyView()
                            }
                        }
                        
                        // Main high-quality image with fade in
                        if let mainImage = mainImage {
                            Image(uiImage: mainImage)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .opacity(isMainImageLoaded ? 1 : 0)
                        }
                    }
                    .frame(width: geometry.size.width, height: geometry.size.height)
                    .offset(y: dragOffset)
                    .clipped()
                    
                    // Next wallpaper (visible when swiping up)
                    if dragOffset < 0, let nextImage = nextWallpaperImage {
                        Image(uiImage: nextImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .offset(y: geometry.size.height + dragOffset)
                            .clipped()
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                
                // Loading indicator for main image
                if isMainImageLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: Color.white))
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                        
                }
                
                // Overlay content
                VStack {
                    // Back button at top - hide/show with animation
                    if showControls {
                        VStack {
                        HStack {
                            WallezDetailGlassButton(systemName: "xmark") {
                                withAnimation(.easeOut(duration: 0.18)) {
                                    isPresented = false
                                }
                            }

                            Spacer()

                            WallezDetailGlassButton(systemName: "iphone") {
                                showPreview = true
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, safeAreaTop + 16)
                        Spacer()
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    // Bottom info panel — shown expanded by default (download/edit/share live here).
                    if showControls {
                        if wallpapers?.count ?? 0 > 1 {
                            Text("Swipe up or down to change wallpapers")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.8))
                                .padding(.horizontal, 24)
                                .padding(.bottom, 8)
                                .transition(.opacity)
                        }

                        if currentWallpaper.isChrono {
                            ChronoPhaseScrubber(wallpaper: currentWallpaper)
                                .frame(maxWidth: max(0, geometry.size.width - 48))
                                .padding(.bottom, 8)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }

                        CollapsibleInfoContainer(
                            wallpaper: currentWallpaper,
                            calculatedMetadata: calculatedMetadata,
                            isExpanded: $isInfoExpanded,
                            showControls: $showControls,
                            isDownloading: isDownloading || isOpeningDownloadSheet,
                            isSharing: isSharing,
                            isPreparing: isPreparing,
                            isFavorited: favoritesManager.isFavorite(currentWallpaper.id),
                            downloadAction: downloadWallpaper,
                            favoriteAction: toggleFavorite,
                            shareAction: shareWallpaper,
                            editAction: editWallpaper,
                            reportAction: reportWallpaper,
                            isProLocked: ProAccessManager.shouldShowLock(for: currentWallpaper, isPremium: userManager.isPremium),
                            onColorSelected: { colorFilterToken = $0 }
                        )
                        .frame(maxWidth: max(0, geometry.size.width - 48))
                        .padding(.bottom, 36)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
            }
            .ignoresSafeArea()
            .onTapGesture {
                if isInfoExpanded {
                    withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
                        isInfoExpanded = false
                    }
                } else {
                    withAnimation(.easeOut(duration: 0.28)) {
                        showControls.toggle()
                    }
                }
            }
            .gesture(
                DragGesture()
                    .onChanged { value in
                        let verticalMovement = value.translation.height
                        let horizontalMovement = value.translation.width

                        // Check if it's a horizontal swipe from left edge (back gesture)
                        if value.startLocation.x < 50 && horizontalMovement > abs(verticalMovement) {
                            // This is a back gesture from left edge - don't process
                            return
                        }

                        // Only process vertical swipes (not horizontal)
                        if abs(verticalMovement) > abs(horizontalMovement) && wallpapers?.count ?? 0 > 1 {
                            // YouTube Shorts style: Allow dragging up to 80% of screen height for smooth interaction
                            let maxOffset = geometry.size.height * 0.8
                            let dampingFactor: CGFloat = 0.82
                            let dampedMovement = verticalMovement * dampingFactor
                            let newDragOffset = max(-maxOffset, min(maxOffset, dampedMovement))

                            withAnimation(.interactiveSpring(response: 0.32, dampingFraction: 0.86)) {
                                dragOffset = newDragOffset
                            }

                            if dragOffset > 12 && previousWallpaperImage == nil && !isLoadingPreviousPreview {
                                isLoadingPreviousPreview = true
                                loadPreviewImage(for: previousWallpaper, isNext: false)
                            } else if dragOffset < -12 && nextWallpaperImage == nil && !isLoadingNextPreview {
                                isLoadingNextPreview = true
                                loadPreviewImage(for: nextWallpaper, isNext: true)
                            }
                        }
                    }
                    .onEnded { value in
                        let verticalMovement = value.translation.height
                        let horizontalMovement = value.translation.width
                        let velocity = value.velocity.height

                        // Check if it's a back gesture from left edge
                        if value.startLocation.x < 50 && horizontalMovement > 100 && horizontalMovement > abs(verticalMovement) {
                            // Dismiss the screen with animation
                            withAnimation(.easeInOut(duration: 0.3)) {
                                isPresented = false
                            }
                            return
                        }

                        // Only process vertical gestures (not horizontal)
                        if abs(verticalMovement) > 30 && abs(verticalMovement) > abs(horizontalMovement) * 1.5 && wallpapers?.count ?? 0 > 1 {

                            // Detect if it's a fast swipe or slow drag based on velocity
                            let isSwipe = abs(velocity) > 500  // 500 points per second threshold

                            // Improved thresholds for better user experience
                            let swipeThreshold = geometry.size.height * 0.12   // 12% for fast swipe (more sensitive)
                            let dragThreshold = geometry.size.height * 0.25    // 25% for slow drag (easier to trigger)

                            let thresholdToUse = isSwipe ? swipeThreshold : dragThreshold


                            if abs(dragOffset) > thresholdToUse {

                                // Add haptic feedback for successful swipe
                                let impactFeedback = UIImpactFeedbackGenerator(style: .light)
                                impactFeedback.impactOccurred()

                                // Animate the outgoing wallpaper fully off-screen before switching,
                                // so the transition feels continuous instead of snapping.
                                let screenHeight = geometry.size.height
                                let offscreen: CGFloat = verticalMovement > 0 ? screenHeight : -screenHeight
                                withAnimation(.interpolatingSpring(stiffness: 300, damping: 30)) {
                                    dragOffset = offscreen
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                    handleSwipeNavigation(direction: verticalMovement > 0 ? .down : .up)
                                }

                            } else {
                                // Snap back to current wallpaper with improved elastic animation
                                withAnimation(.interpolatingSpring(stiffness: 400, damping: 35)) {
                                    dragOffset = 0
                                }
                            }
                        } else {
                            // Only handle non-tap drag gestures - taps are handled by onTapGesture
                            if abs(verticalMovement) >= 10 || abs(horizontalMovement) >= 10 {
                                // Snap back if gesture wasn't recognized as a valid swipe
                                withAnimation(.interpolatingSpring(stiffness: 300, damping: 30)) {
                                    dragOffset = 0
                                }
                            }
                        }
                    }
            )
            .onAppear {
                safeAreaTop = getKeyWindow()?.safeAreaInsets.top ?? 0
                startOpeningWorkIfNeeded()
            }
            .onDisappear {
                // Hide any active toasts when leaving the detail screen
                toastManager.hideToast()
                // Cancel in-flight preview loads
                nextPreviewTask?.cancel()
                previousPreviewTask?.cancel()
            }
        }
        .navigationBarHidden(true)
        .preferredColorScheme(.dark)
        .statusBar(hidden: false)
        .ignoresSafeArea()
        .interactiveDismissDisabled(false)
        .overlay {
            if showDownloadOptions {
                DownloadOptionsSheet(
                    isPresented: $showDownloadOptions,
                    isPremium: userManager.isPremium,
                    isRewardReady: adManager.isRewardAdReady,
                    onStandard: downloadStandard,
                    onOriginal: downloadOriginal,
                    onUnlockPremium: { showPaywall = true }
                )
                .transition(.opacity)
                .zIndex(50)
            }
        }
        .overlay(alignment: .center) {
            if isDownloading {
                // Progress indicator during download
                HStack(spacing: 12) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Saving to Photos...")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .transition(AnyTransition.opacity.animation(.easeInOut))
            } else if isSharing {
                // Progress indicator during share preparation
                HStack(spacing: 12) {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    Text("Preparing to share...")
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(.ultraThinMaterial)
                .clipShape(Capsule())
                .transition(AnyTransition.opacity.animation(.easeInOut))
            }
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallContentView(showCloseButton: true) {
                showPaywall = false
            }
        }
        .overlay {
            if let sheet = editSheet {
                EditWallpaperScreen(
                    wallpaper: currentWallpaper,
                    originalImage: sheet.image,
                    isPresented: Binding(
                        get: { editSheet != nil },
                        set: { isOpen in
                            guard !isOpen else { return }
                            withAnimation(.easeInOut(duration: 0.24)) {
                                editSheet = nil
                                showControls = true
                            }
                        }
                    )
                )
                .environmentObject(FilterLockManager.shared)
                .environmentObject(AdManager.shared)
                .environmentObject(UserManager.shared)
                .transition(.opacity)
                .zIndex(80)
            }
        }
        .onChange(of: showDownloadOptions) { isOpen in
            if isOpen { isOpeningDownloadSheet = false }
        }
        .fullScreenCover(isPresented: $showPreview) {
            WallpaperPreviewScreen(wallpaper: currentWallpaper, isPresented: $showPreview)
        }
        .fullScreenCover(isPresented: Binding(
            get: { colorFilterToken != nil },
            set: { if !$0 { colorFilterToken = nil } }
        )) {
            if let token = colorFilterToken {
                NavigationStack {
                    FilteredWallpaperScreen(
                        title: token,
                        wallpapers: [],
                        contentType: .colors
                    )
                }
            }
        }
        .alert("Wallpaper Downloaded", isPresented: $showPhotoAlert) {
            Button("View in Photos") {
                ToastManager.openPhotosApp()
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("Photo Permission Required", isPresented: $showPermissionAlert) {
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .overlay(alignment: .bottom) {
            if toastManager.showToast && editSheet == nil {
                ToastView(
                    message: toastManager.toastMessage,
                    type: toastManager.toastType,
                    isPresented: $toastManager.showToast,
                    actionLabel: toastManager.actionLabel,
                    action: toastManager.action
                )
                .padding(.bottom, 100)
            }
        }
    }
    
    private func loadMainImage(preserveCurrentImage: Bool = false) {
        let requestID = UUID()
        mainImageLoadID = requestID
        let requestedWallpaperID = currentWallpaper.id
        isMainImageLoading = true
        if !preserveCurrentImage {
            mainImage = nil
            isMainImageLoaded = false
        }

        let thumbnailUrl = currentWallpaper.thumbnail.isEmpty ? currentWallpaper.imageUrl : currentWallpaper.thumbnail
        let thumbURL = URL(string: thumbnailUrl)
        let imageUrl = currentWallpaper.imageUrl

        // Step 1: Decode thumbnail on background thread (cache hit fast path)
        Task.detached(priority: .userInitiated) {
            let thumbImage: UIImage? = ImageCache.shared.getUIImage(for: thumbURL)
                ?? (thumbURL.flatMap { URLCache.shared.cachedResponse(for: URLRequest(url: $0)) }
                    .flatMap { UIImage(data: $0.data) })

            if let thumbImage {
                await MainActor.run {
                    guard self.mainImageLoadID == requestID,
                          self.currentWallpaper.id == requestedWallpaperID else { return }
                    self.mainImage = thumbImage
                    self.isMainImageLoaded = true
                    self.isMainImageLoading = false
                }
            }
        }

        // Step 2: Load full-res image (cached or download) — must run on MainActor
        loadCachedImage(from: imageUrl) { image in
            DispatchQueue.main.async {
                guard self.mainImageLoadID == requestID,
                      self.currentWallpaper.id == requestedWallpaperID else { return }
                if let image {
                    self.mainImage = image
                    self.isMainImageLoaded = true
                }
                self.isMainImageLoading = false
            }
        }
    }

    private func startOpeningWorkIfNeeded() {
        guard !didStartOpeningWork else { return }
        didStartOpeningWork = true

        loadMainImage()
        setupAdjacentWallpapers()

        Task { @MainActor in
            await Task.yield()
            startImageMetadataCalculation()

            trackWallpaperView()
            RecentlyViewedManager.shared.recordView(currentWallpaper)

            if currentWallpaper.colors.isEmpty || currentWallpaper.source.isEmpty {
                let merged = FirebaseManager.shared.resolvedWallpaper(matching: currentWallpaper)
                if merged.colors != currentWallpaper.colors || merged.source != currentWallpaper.source {
                    currentWallpaper = merged
                }
            }
            if currentWallpaper.colors.isEmpty {
                fetchFullWallpaperDataIfNeeded()
            }

            syncWidgetDataIfNeeded()

            try? await Task.sleep(nanoseconds: 220_000_000)
            guard !Task.isCancelled else { return }
            preloadAdjacentPreviewImages()
        }
    }
    
    private func startImageMetadataCalculation() {
        // Start background calculation of image dimensions and size
        ImageMetadataCache.shared.getMetadata(for: currentWallpaper.imageUrl) { metadata in
            self.calculatedMetadata = metadata
        }
    }
    
    private func setupAdjacentWallpapers() {
        guard let wallpapers = wallpapers, wallpapers.count > 1 else { 
            return 
        }
        
        // Set next wallpaper
        let nextIndex = (currentWallpaperIndex + 1) % wallpapers.count
        nextWallpaper = wallpapers[nextIndex]
        
        // Set previous wallpaper
        let previousIndex = currentWallpaperIndex == 0 ? wallpapers.count - 1 : currentWallpaperIndex - 1
        previousWallpaper = wallpapers[previousIndex]
    }

    private func preloadAdjacentPreviewImages() {
        guard wallpapers?.count ?? 0 > 1 else { return }
        if previousWallpaperImage == nil, !isLoadingPreviousPreview {
            isLoadingPreviousPreview = true
            loadPreviewImage(for: previousWallpaper, isNext: false)
        }
        if nextWallpaperImage == nil, !isLoadingNextPreview {
            isLoadingNextPreview = true
            loadPreviewImage(for: nextWallpaper, isNext: true)
        }
    }

    private func loadPreviewImage(for wallpaper: Wallpaper?, isNext: Bool) {
        guard let wallpaper else { return }

        let previewURLString = wallpaper.thumbnail.isEmpty ? wallpaper.imageUrl : wallpaper.thumbnail
        guard let url = URL(string: previewURLString) else { return }

        if isNext {
            nextPreviewTask?.cancel()
            nextPreviewTask = Task {
                guard let image = await WallpaperImageLoader.load(from: url.absoluteString),
                      !Task.isCancelled else {
                    await MainActor.run { isLoadingNextPreview = false }
                    return
                }
                await MainActor.run {
                    nextWallpaperImage = image
                    isLoadingNextPreview = false
                }
            }
        } else {
            previousPreviewTask?.cancel()
            previousPreviewTask = Task {
                guard let image = await WallpaperImageLoader.load(from: url.absoluteString),
                      !Task.isCancelled else {
                    await MainActor.run { isLoadingPreviousPreview = false }
                    return
                }
                await MainActor.run {
                    previousWallpaperImage = image
                    isLoadingPreviousPreview = false
                }
            }
        }
    }
    
    private func shareWallpaper() {
        isSharing = true
        Task { @MainActor in
            await Task.yield()
            toastManager.showInfoToast(message: "Preparing to share…")
            if let alreadyLoaded = mainImage {
                performShareWithImage(alreadyLoaded)
            } else {
                loadCachedImage(from: currentWallpaper.imageUrl) { cachedImage in
                    guard let image = cachedImage else {
                        DispatchQueue.main.async {
                            toastManager.showErrorToast(message: "Failed to load image")
                            isSharing = false
                        }
                        return
                    }
                    performShareWithImage(image)
                }
            }
        }
    }

    private func performShareWithImage(_ image: UIImage) {
        // Write JPEG to a temp file off the main thread to avoid blocking UI
        DispatchQueue.global(qos: .userInitiated).async {
            let cachesDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            let fileName = "\(self.currentWallpaper.wallpaperName)_share.jpg"
            let fileURL = cachesDirectory.appendingPathComponent(fileName)

            guard let imageData = image.jpegData(compressionQuality: 0.85) else {
                DispatchQueue.main.async {
                    self.toastManager.showErrorToast(message: "Failed to prepare image for sharing")
                    self.isSharing = false
                }
                return
            }

            do {
                try imageData.write(to: fileURL)
            } catch {
                DispatchQueue.main.async {
                    self.toastManager.showErrorToast(message: "Failed to prepare image for sharing")
                    self.isSharing = false
                }
                return
            }

            DispatchQueue.main.async {
                // Hide "Preparing to share..." toast immediately before showing share sheet
                self.toastManager.hideToast()
                
                let activityVC = UIActivityViewController(
                    activityItems: [fileURL],
                    applicationActivities: nil
                )
                activityVC.excludedActivityTypes = [.assignToContact, .addToReadingList]
                activityVC.completionWithItemsHandler = { _, completed, _, _ in
                    try? FileManager.default.removeItem(at: fileURL)
                    DispatchQueue.main.async {
                        self.isSharing = false
                        // Only show ad if user actually completed the share
                        if completed {
                            self.adManager.showInterstitialAd {}
                        }
                    }
                }

                guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                      let window = windowScene.windows.first,
                      let rootVC = window.rootViewController else {
                    self.isSharing = false
                    return
                }

                var topVC = rootVC
                while let presentedVC = topVC.presentedViewController {
                    topVC = presentedVC
                }

                if let popover = activityVC.popoverPresentationController {
                    popover.sourceView = window
                    popover.sourceRect = CGRect(x: window.bounds.midX, y: window.bounds.midY, width: 0, height: 0)
                }

                topVC.present(activityVC, animated: true) {
                    self.isSharing = false
                }
            }
        }
    }

    private func editWallpaper() {
        if let mainImage {
            openEditScreen(with: mainImage)
            isPreparing = false
            return
        }
        isPreparing = true
        Task { @MainActor in
            await Task.yield()
            performEdit()
        }
    }

    private func performEdit() {
        if let alreadyLoaded = mainImage {
            self.openEditScreen(with: alreadyLoaded)
            self.isPreparing = false
            return
        }

        loadCachedImage(from: currentWallpaper.imageUrl) { cachedImage in
            guard let image = cachedImage else {
                DispatchQueue.main.async {
                    toastManager.showErrorToast(message: "Failed to load image")
                    isPreparing = false
                }
                return
            }

            DispatchQueue.main.async {
                self.openEditScreen(with: image)
                self.isPreparing = false
            }
        }
    }

    private func openEditScreen(with image: UIImage) {
        withAnimation(.easeInOut(duration: 0.26)) {
            showControls = false
            editSheet = EditWallpaperSheet(image: image)
        }
    }

    private func loadCachedImage(from urlString: String, completion: @escaping (UIImage?) -> Void) {
        guard let url = URL(string: urlString) else {
            completion(nil)
            return
        }

        // Check in-memory UIImage cache first (populated by CachedAsyncImage)
        if let memCached = ImageCache.shared.getUIImage(for: url) {
            completion(memCached)
            return
        }

        // Check HTTP URL cache second
        let cache = URLCache.shared
        if let cachedResponse = cache.cachedResponse(for: URLRequest(url: url)),
           let image = UIImage(data: cachedResponse.data) {
            // Populate in-memory cache for faster future access
            ImageCache.shared.setUIImage(image, for: url)
            completion(image)
        } else {
            // If not cached, download the image
            downloadImage(from: urlString, completion: completion)
        }
    }

    private func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage? {
        let size = image.size
        let aspectRatio = size.width / size.height
        var newSize: CGSize

        if size.width > maxDimension || size.height > maxDimension {
            if aspectRatio > 1 {
                newSize = CGSize(width: maxDimension, height: maxDimension / aspectRatio)
            } else {
                newSize = CGSize(width: maxDimension * aspectRatio, height: maxDimension)
            }
        } else {
            newSize = size
        }

        UIGraphicsBeginImageContextWithOptions(newSize, false, 1.0)
        image.draw(in: CGRect(origin: .zero, size: newSize))
        let resizedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return resizedImage
    }

    
    /// Entry point from the action bar — premium/exclusive wallpapers route to the
    /// paywall; everything else opens the glass download-options sheet.
    private func downloadWallpaper() {
        isOpeningDownloadSheet = true
        Task { @MainActor in
            await Task.yield()
            if ProAccessManager.shouldShowLock(for: currentWallpaper, isPremium: userManager.isPremium) {
                isOpeningDownloadSheet = false
                showPaywall = true
                return
            }
            withAnimation(.easeOut(duration: 0.2)) {
                showDownloadOptions = true
            }
        }
    }

    // MARK: Download options

    /// Standard Full HD (1080×1920) via CloudFront transform. Free users see an
    /// interstitial after the save completes.
    private func downloadStandard() {
        let url = WallpaperImageURL.standardHD(currentWallpaper.imageUrl)
        startDownload(urlString: url, showInterstitialAfter: !userManager.isPremium)
    }

    /// Original full-resolution download. Free users must watch a rewarded ad;
    /// Premium users download directly.
    private func downloadOriginal() {
        let url = WallpaperImageURL.original(currentWallpaper.imageUrl)

        if userManager.isPremium {
            startDownload(urlString: url, showInterstitialAfter: false)
            return
        }

        if adManager.isRewardAdReady {
            adManager.showRewardAd { earned in
                DispatchQueue.main.async {
                    if earned {
                        startDownload(urlString: url, showInterstitialAfter: false)
                    } else {
                        toastManager.showErrorToast(message: "Watch the full video to download original quality")
                    }
                }
            }
        } else {
            // Reward ad unavailable — gracefully fall back to Full HD.
            toastManager.showInfoToast(message: "Reward ad not ready — saving Full HD instead")
            downloadStandard()
        }
    }

    private func startDownload(urlString: String, showInterstitialAfter: Bool) {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch status {
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { st in
                DispatchQueue.main.async {
                    if st == .authorized || st == .limited {
                        self.performDownload(urlString: urlString, showInterstitialAfter: showInterstitialAfter)
                    } else {
                        self.showPermissionAlert = true
                    }
                }
            }
        case .authorized, .limited:
            performDownload(urlString: urlString, showInterstitialAfter: showInterstitialAfter)
        default:
            showPermissionAlert = true
        }
    }

    private func performDownload(urlString: String, showInterstitialAfter: Bool) {
        Task { @MainActor in
            isDownloading = true
            await Task.yield()
            runDownload(urlString: urlString, showInterstitialAfter: showInterstitialAfter)
        }
    }

    private func runDownload(urlString: String, showInterstitialAfter: Bool) {

        // Cache-aware: reuses the already-loaded original; fetches the
        // transformed (Full HD) URL fresh when it isn't cached.
        loadCachedImage(from: urlString) { image in
            DispatchQueue.main.async {
                guard let downloadedImage = image else {
                    self.isDownloading = false
                    self.toastManager.showErrorToast(message: "Failed to download wallpaper")
                    return
                }

                // Convert to JPEG for Photos compatibility.
                guard let jpegData = downloadedImage.jpegData(compressionQuality: 0.95),
                      let jpegImage = UIImage(data: jpegData) else {
                    self.isDownloading = false
                    self.toastManager.showErrorToast(message: "Failed to convert image format")
                    return
                }

                PHPhotoLibrary.shared().performChanges {
                    PHAssetChangeRequest.creationRequestForAsset(from: jpegImage)
                } completionHandler: { success, _ in
                    DispatchQueue.main.async {
                        self.isDownloading = false
                        if success {
                            if showInterstitialAfter && !self.userManager.isPremium {
                                self.adManager.showInterstitialAd {
                                    self.toastManager.showSuccessToast(message: "Saved to Photos")
                                }
                            } else {
                                self.toastManager.showSuccessToast(message: "Saved to Photos")
                            }
                        } else {
                            self.toastManager.showErrorToast(message: "Failed to save wallpaper")
                        }
                    }
                }
            }
        }
    }
    
    private func toggleFavorite() {
        let isAdded = favoritesManager.toggleFavorite(wallpaper: currentWallpaper)
        toastManager.showFavoriteToast(wallpaperName: currentWallpaper.wallpaperName, isAdded: isAdded)
    }
    
    func downloadImage(from urlString: String, completion: @escaping (UIImage?) -> Void) {
        guard URL(string: urlString) != nil else {
            print("Invalid URL: \(urlString)")
            completion(nil)
            return
        }

        Task {
            let image = await WallpaperImageLoader.load(from: urlString)
            completion(image)
        }
    }

    private func getKeyWindow() -> UIWindow? {
        guard Thread.isMainThread else {
            var window: UIWindow?
            DispatchQueue.main.sync {
                window = getKeyWindow()
            }
            return window
        }
        
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first(where: { $0.isKeyWindow }) else {
            return nil
        }
        return window
    }

    private func reportWallpaper() {
        let subject = "Wallez: Report Wallpaper"
        let body = """
        Report for: \(currentWallpaper.wallpaperName)
        ID: \(currentWallpaper.id)
        
        Issue:
        
        
        Device: \(UIDevice.current.model) - iOS \(UIDevice.current.systemVersion)
        """
        
        let email = "droidates@gmail.com"
        let urlString = "mailto:\(email)?subject=\(subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")&body=\(body.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
    
    private func showShareSheet() {
        guard let window = getKeyWindow() else { return }
        
        // Create a temporary file URL with the wallpaper name
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(currentWallpaper.wallpaperName).png")
        
        // Load the cached image
        loadCachedImage(from: currentWallpaper.imageUrl) { cachedImage in
            guard let image = cachedImage,
                  let imageData = image.pngData() else {
                DispatchQueue.main.async {
                    toastManager.showErrorToast(message: "Failed to prepare image")
                    isSharing = false
                }
                return
            }
            
            do {
                try imageData.write(to: tempURL)
                
                DispatchQueue.main.async {
                    let activityVC = UIActivityViewController(
                        activityItems: [tempURL],
                        applicationActivities: nil
                    )
                    activityVC.excludedActivityTypes = [.assignToContact, .addToReadingList]
                    
                    activityVC.popoverPresentationController?.sourceView = window
                    activityVC.popoverPresentationController?.sourceRect = CGRect(
                        x: window.bounds.midX,
                        y: window.bounds.midY,
                        width: 0,
                        height: 0
                    )
                    
                    window.rootViewController?.present(activityVC, animated: true) {
                        self.isSharing = false
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    toastManager.showErrorToast(message: "Failed to prepare image for sharing")
                    isSharing = false
                }
            }
        }
    }
    
    // MARK: - Background Full Data Fetch

    /// When navigating from a banner tap, we create a stub Wallpaper with only 3 fields
    /// (imageUrl, thumbnail, wallpaperName) to allow instant navigation. This function
    /// fetches the complete wallpaper data in the background and updates currentWallpaper.
    private func fetchFullWallpaperDataIfNeeded() {
        let wallpaperId = currentWallpaper.id
        Task {
            if let full = try? await FirebaseManager.shared.fetchWallpaperById(wallpaperId, collection: AppConfig.homeCollection) {
                await MainActor.run { currentWallpaper = full }
            }
        }
    }

    private func syncWidgetDataIfNeeded() {
        ChronoManager.syncWallOfDay(with: currentWallpaper)
        if currentWallpaper.isChrono {
            ChronoManager.syncChronoWidget(with: currentWallpaper)
            if #available(iOS 16.2, *) {
                WallezLiveActivityManager.startChronoCountdown(wallpaper: currentWallpaper)
            }
        }
        if let list = wallpapers, !list.isEmpty {
            ChronoManager.syncDiscoverCarousel(with: list, currentIndex: currentWallpaperIndex)
        }
    }

    // MARK: - View and Ad Tracking

    private func trackWallpaperView() {
        viewCountManager.recordWallpaperView()
        
        // Check if we should show interstitial ad for view count
        if viewCountManager.shouldShowInterstitialForView() {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.adManager.showInterstitialAd {
                    // Ad completed
                }
            }
        }
    }
    
    private func trackSwipeInDetailScreen() {
        viewCountManager.recordSwipeInDetailScreen()
    }
    
    // MARK: - Swipe Navigation
    private func handleSwipeNavigation(direction: SwipeDirection) {
        guard let wallpapers = wallpapers, wallpapers.count > 1 else { 
            return 
        }
        
        let newIndex: Int
        let newWallpaper: Wallpaper
        let preloadedImage: UIImage?
        
        switch direction {
        case .up:
            newIndex = (currentWallpaperIndex + 1) % wallpapers.count
            newWallpaper = wallpapers[newIndex]
            preloadedImage = nextWallpaperImage
        case .down:
            newIndex = currentWallpaperIndex == 0 ? wallpapers.count - 1 : currentWallpaperIndex - 1
            newWallpaper = wallpapers[newIndex]
            preloadedImage = previousWallpaperImage
        }
        
        guard newIndex >= 0 && newIndex < wallpapers.count else {
            return
        }
        
        dragOffset = 0
        currentWallpaper = newWallpaper
        currentWallpaperIndex = newIndex
        
        // Reset loading states
        isLoadingNextPreview = false
        isLoadingPreviousPreview = false
        
        // Use preloaded image if available
        if let preloadedImage = preloadedImage {
            mainImage = preloadedImage
            isMainImageLoaded = true
            isMainImageLoading = true
            loadMainImage(preserveCurrentImage: true)
        } else {
            loadMainImage()
        }
        
        // Reset metadata
        calculatedMetadata = nil
        startImageMetadataCalculation()
        
        // Clear old preview images
        nextWallpaperImage = nil
        previousWallpaperImage = nil
        
        setupAdjacentWallpapers()
        
        // Track swipe only. Interstitials during swipe navigation caused WebKit
        // stalls on physical devices and made the detail screen feel frozen.
        trackSwipeInDetailScreen()
        
        // Haptic feedback
        let impactFeedback = UIImpactFeedbackGenerator(style: .light)
        impactFeedback.impactOccurred()
    }
}

struct InfoItem: View {
    let icon: String
    let value: String
    var large: Bool = false

    var body: some View {
        HStack(spacing: large ? 10 : 8) {
            Image(systemName: icon)
                .font(.system(size: large ? 17 : 14, weight: .medium))
                .frame(width: large ? 22 : 18, alignment: .center)
            Text(value)
                .font(.system(size: large ? 16 : 14, weight: .medium))
        }
    }
}

struct CircleActionButton: View {
    let icon: String
    var isActive: Bool = false
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            guard !isLoading else { return }
            Task { @MainActor in
                await Task.yield()
                action()
            }
        } label: {
            Group {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(0.95)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundStyle(isActive ? Color.red : .white)
                }
            }
            .frame(width: 52, height: 52)
            .background(
                Color.clear.wallezGlass(in: Circle(), shadow: 8)
                    .environment(\.colorScheme, .dark)
            )
            .wallezChromeStroke(in: Circle())
        }
        .disabled(isLoading)
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.2), value: isLoading)
    }
}

class ImageToShare: NSObject, UIActivityItemSource {
    let image: UIImage
    let title: String
    let url: URL
    
    init(image: UIImage, title: String, url: URL) {
        self.image = image
        self.title = title
        self.url = url
        super.init()
    }
    
    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        return url
    }
    
    func activityViewController(_ activityViewController: UIActivityViewController, itemForActivityType activityType: UIActivity.ActivityType?) -> Any? {
        switch activityType {
        case .saveToCameraRoll, .copyToPasteboard:
            return image
        default:
            return url
        }
    }
    
    func activityViewController(_ activityViewController: UIActivityViewController, subjectForActivityType activityType: UIActivity.ActivityType?) -> String {
        return title
    }
    
    func activityViewController(_ activityViewController: UIActivityViewController, thumbnailImageForActivityType activityType: UIActivity.ActivityType?, suggestedSize size: CGSize) -> UIImage? {
        return image
    }
}

struct CollapsibleInfoContainer: View {
    let wallpaper: Wallpaper
    let calculatedMetadata: ImageMetadata?
    @Binding var isExpanded: Bool
    @Binding var showControls: Bool
    let isDownloading: Bool
    let isSharing: Bool
    let isPreparing: Bool
    let isFavorited: Bool
    let downloadAction: () -> Void
    let favoriteAction: () -> Void
    let shareAction: () -> Void
    let editAction: () -> Void
    let reportAction: () -> Void
    var isProLocked: Bool = false
    var onColorSelected: ((String) -> Void)? = nil

    @State private var showInfoDialog = false
    @State private var showReportDialog = false

    private let horizontalInset: CGFloat = 20
    private let cornerRadius: CGFloat = 40

    private var displayDimensions: String {
        calculatedMetadata?.dimensions ?? wallpaper.dimensions
    }

    private var displaySize: String {
        calculatedMetadata?.size ?? wallpaper.size
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerSection

            if isExpanded {
                expandedSection
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity
                    ))
            }
        }
        .background(
            Color.clear.wallezGlass(
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous),
                shadow: 22
            )
            .environment(\.colorScheme, .dark)
        )
        .wallezChromeStroke(in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
        .animation(.spring(response: 0.48, dampingFraction: 0.86), value: isExpanded)
        .alert("Information", isPresented: $showInfoDialog) {
            Button("OK") { }
        } message: {
            Text("This wallpaper is protected by copyright. All rights reserved.")
        }
        .alert("Report", isPresented: $showReportDialog) {
            Button("Cancel", role: .cancel) { }
            Button("Report") { reportAction() }
        } message: {
            Text("Report this wallpaper for inappropriate content or copyright issues.")
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: isExpanded ? .top : .center, spacing: 12) {
                Group {
                    if isExpanded {
                        expandedTitleBlock
                    } else {
                        Text(wallpaper.wallpaperName)
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: isExpanded ? "chevron.down" : "chevron.up")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: 32, height: 32)
            }
            .padding(.horizontal, horizontalInset)
            .padding(.top, isExpanded ? 22 : 20)
            .padding(.bottom, isExpanded && !wallpaper.colors.isEmpty ? 0 : (isExpanded ? 14 : 20))
            .contentShape(Rectangle())
            .onTapGesture { toggleExpanded() }

            if isExpanded, !wallpaper.colors.isEmpty {
                WallpaperColorSwatches(
                    colors: wallpaper.colors,
                    dotSize: 40,
                    fullWidth: true,
                    onColorTap: onColorSelected
                )
                .padding(.horizontal, horizontalInset)
                .padding(.top, 14)
                .padding(.bottom, 16)
            }
        }
    }

    private var expandedTitleBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text(wallpaper.wallpaperName)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)

                if isProLocked {
                    ProCollectionBadge(label: "Pro", compact: true)
                }
            }
            .padding(.bottom, 8)

            if !wallpaper.source.isEmpty {
                Text(wallpaper.source)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white.opacity(0.78))
                    .lineLimit(1)
            }
        }
    }

    private var expandedSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    InfoItem(icon: "arrow.down.circle", value: "\(wallpaper.downloads) Downloads", large: true)
                    InfoItem(icon: "aspectratio", value: displayDimensions, large: true)
                    infoLink(title: "INFO", icon: "info.circle") { showInfoDialog = true }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 16) {
                    InfoItem(icon: "eye", value: "\(wallpaper.views) Views", large: true)
                    InfoItem(icon: "internaldrive", value: displaySize, large: true)
                    infoLink(title: "REPORT", icon: "flag") { showReportDialog = true }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundColor(.white)
            .padding(.horizontal, horizontalInset)

            HStack(spacing: 0) {
                CircleActionButton(icon: "arrow.down.circle", isLoading: isDownloading, action: downloadAction)
                Spacer(minLength: 0)
                CircleActionButton(icon: isFavorited ? "heart.fill" : "heart", isActive: isFavorited, action: favoriteAction)
                Spacer(minLength: 0)
                CircleActionButton(icon: "square.and.arrow.up", isLoading: isSharing, action: shareAction)
                Spacer(minLength: 0)
                CircleActionButton(icon: "pencil", isLoading: isPreparing, action: editAction)
            }
            .padding(.horizontal, horizontalInset)
            .padding(.bottom, 18)
        }
    }

    private func infoLink(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .medium))
                    .frame(width: 22, alignment: .center)
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .underline()
            }
            .foregroundColor(.white)
        }
        .buttonStyle(.plain)
    }

    private func toggleExpanded() {
        withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) {
            if !showControls {
                showControls = true
            } else {
                isExpanded.toggle()
            }
        }
    }
}

/// Push-friendly wrapper when `isPresented` is owned locally.
struct WallpaperDetailDestination: View {
    let wallpaper: Wallpaper
    let wallpapers: [Wallpaper]?
    let currentIndex: Int?
    @State private var isPresented = true

    init(wallpaper: Wallpaper, wallpapers: [Wallpaper]? = nil, currentIndex: Int? = nil) {
        self.wallpaper = wallpaper
        self.wallpapers = wallpapers
        self.currentIndex = currentIndex
    }

    var body: some View {
        WallpaperDetailScreen(
            wallpaper: wallpaper,
            isPresented: $isPresented,
            wallpapers: wallpapers,
            currentIndex: currentIndex
        )
    }
}
