// EditWallpaperScreen.swift
import SwiftUI
import PhotosUI
import CoreImage
import CoreImage.CIFilterBuiltins

// MARK: - Edit Option Types
enum EditOption: String, CaseIterable {
    case filters = "Filters"
    case brightness = "Brightness"
    case contrast = "Contrast"
    case saturation = "Saturation"
    case blur = "Blur"
    
    var icon: String {
        switch self {
        case .filters: return "camera.filters"
        case .brightness: return "sun.max.fill"
        case .contrast: return "circle.lefthalf.filled"
        case .saturation: return "drop.fill"
        case .blur: return "circle.dotted"
        }
    }

    var compactTitle: String {
        switch self {
        case .filters: return "Styles"
        case .brightness: return "Light"
        case .contrast: return "Contrast"
        case .saturation: return "Color"
        case .blur: return "Blur"
        }
    }

    var defaultValue: Double? {
        switch self {
        case .filters: return nil
        case .brightness: return 0
        case .contrast: return 0
        case .saturation: return 0
        case .blur: return 0
        }
    }

    var sliderRange: ClosedRange<Double>? {
        switch self {
        case .filters: return nil
        case .brightness, .contrast, .saturation: return -100...100
        case .blur: return 0...100
        }
    }
}


struct EditWallpaperScreen: View {
    // MARK: - Properties
    let wallpaper: Wallpaper
    let originalImage: UIImage
    @Binding var isPresented: Bool
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var filterLockManager: FilterLockManager
    @EnvironmentObject private var adManager: AdManager
    @EnvironmentObject private var userManager: UserManager
    
    // Edit options
    @State private var selectedEditOption: EditOption = .filters
    
    // Filter properties
    @State private var selectedFilter: WallpaperFilter = .noFilter
    
    // Adjustment properties
    @State private var brightness: Double = 0.0
    @State private var contrast: Double = 0.0
    @State private var saturation: Double = 0.0
    @State private var blurAmount: Double = 0.0
    
    // UI State
    @State private var processedImage: UIImage?
    @State private var isProcessing = false
    @StateObject private var toastManager = ToastManager.shared
    @State private var showFilterUnlockSheet = false
    @State private var showPremiumUpgradeDialog = false
    @State private var showPaywall = false
    @State private var showEditorControls = false
    @State private var renderTask: Task<Void, Never>?
    
    // Individual feature unlock state
    @State private var unlockedFeatures: Set<EditOption> = []

    
    // MARK: - Body
    var body: some View {
        ZStack {
            fullScreenPreview
                .ignoresSafeArea()
                .onTapGesture {
                    toggleEditorControls()
                }

            if showEditorControls {
                editorScrim
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            if showEditorControls {
                VStack(spacing: 0) {
                    topChrome

                    Spacer(minLength: 0)

                    bottomControlDock
                        .padding(.horizontal, 14)
                        .padding(.bottom, 12)
                }
                .transition(.asymmetric(
                    insertion: .opacity.combined(with: .move(edge: .bottom)),
                    removal: .opacity
                ))
                .zIndex(1)
            }
        }
        .statusBarHidden()
        .overlay(alignment: .bottom) {
            if toastManager.showToast {
                ToastView(
                    message: toastManager.toastMessage,
                    type: toastManager.toastType,
                    isPresented: $toastManager.showToast,
                    actionLabel: toastManager.actionLabel,
                    action: toastManager.action
                )
                .padding(.bottom, toastBottomPadding)
                .zIndex(3)
            }
        }
        .sheet(isPresented: $showFilterUnlockSheet) {
            FilterUnlockSheet(
                wallpaperId: wallpaper.id,
                lockedFilters: filterLockManager.getLockedFilters(for: wallpaper.id),
                isPresented: $showFilterUnlockSheet
            )
        }
        .overlay {
            if showPremiumUpgradeDialog {
                PremiumUpgradeDialog(
                    isPresented: $showPremiumUpgradeDialog,
                    wallpaperId: wallpaper.id,
                    unlockedFeatures: $unlockedFeatures,
                    theme: theme,
                    onUpgrade: {
                        showPaywall = true
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                .animation(.easeInOut(duration: 0.3), value: showPremiumUpgradeDialog)
            }
        }
        .fullScreenCover(isPresented: $showPaywall) {
            PaywallContentView(showCloseButton: true) {
                showPaywall = false
            }
        }
        .onDisappear {
            renderTask?.cancel()
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.2).delay(0.12)) {
                showEditorControls = true
            }
        }
    }
    
    // MARK: - Helper Functions
    
    private func isPremiumFeature(_ option: EditOption) -> Bool {
        // Check if user has premium status or feature is individually unlocked
        let isPremiumUser = userManager.isPremium
        let isIndividuallyUnlocked = unlockedFeatures.contains(option)
        
        switch option {
        case .filters:
            return false // Filters are always accessible (with individual filter locks)
        case .brightness, .contrast, .saturation, .blur:
            return !isPremiumUser && !isIndividuallyUnlocked // Require premium or individual unlock
        }
    }
    
    // MARK: - Views
    private func closeEditor() {
        withAnimation(.easeOut(duration: 0.22)) {
            showEditorControls = false
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            isPresented = false
        }
    }

    private var toastBottomPadding: CGFloat {
        guard showEditorControls else { return 28 }
        return selectedEditOption == .filters ? 224 : 190
    }

    private func toggleEditorControls() {
        withAnimation(.easeOut(duration: 0.28)) {
            showEditorControls.toggle()
        }
    }

    private var topChrome: some View {
        HStack(alignment: .center, spacing: 10) {
            Button(action: closeEditor) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .background(
                Color.clear.wallezGlass(in: Circle(), interactive: true, shadow: 12)
                    .environment(\.colorScheme, .dark)
            )
            .wallezChromeStroke(in: Circle())

            Button {
                resetAllFilters()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(hasEdits ? .white : .white.opacity(0.45))
                    .frame(width: 44, height: 44)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .disabled(!hasEdits)
            .background(
                Color.clear.wallezGlass(in: Circle(), interactive: true, shadow: 12)
                    .environment(\.colorScheme, .dark)
            )
            .wallezChromeStroke(in: Circle())

            Spacer()

            Button {
                downloadEditedWallpaper()
            } label: {
                HStack(spacing: 8) {
                    if isProcessing {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .scaleEffect(0.72)
                    } else {
                        Image(systemName: "square.and.arrow.down")
                            .font(.system(size: 15, weight: .semibold))
                    }

                    Text("Save")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .frame(height: 44)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(isProcessing)
            .opacity(isProcessing ? 0.86 : 1)
            .background(
                Color.clear.wallezGlass(in: Capsule(), interactive: true, shadow: 12)
                    .environment(\.colorScheme, .dark)
            )
            .wallezChromeStroke(in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .zIndex(10)
    }

    private var fullScreenPreview: some View {
        GeometryReader { proxy in
            ZStack {
                Image(uiImage: displayImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()

                if isProcessing {
                    VStack {
                        Spacer()
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            .padding(12)
                            .background(.ultraThinMaterial, in: Circle())
                            .padding(.bottom, 178)
                    }
                    .allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
        }
        .background(Color.black)
    }

    private var editorScrim: some View {
        VStack(spacing: 0) {
            LinearGradient(
                colors: [.black.opacity(0.58), .black.opacity(0.15), .clear],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 170)

            Spacer()

            LinearGradient(
                colors: [.clear, .black.opacity(0.28), .black.opacity(0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 260)
        }
    }

    private var bottomControlDock: some View {
        let shape = RoundedRectangle(cornerRadius: 34, style: .continuous)

        return VStack(spacing: 14) {
            if selectedEditOption == .filters {
                filtersSection
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else if let range = selectedEditOption.sliderRange,
                      let defaultValue = selectedEditOption.defaultValue {
                adjustmentSliderSection(
                    title: selectedEditOption.rawValue,
                    icon: selectedEditOption.icon,
                    value: binding(for: selectedEditOption),
                    range: range,
                    defaultValue: defaultValue
                )
                .transition(.asymmetric(
                    insertion: .move(edge: .bottom).combined(with: .opacity),
                    removal: .opacity
                ))
            }

            editOptionsToolbar
                .padding(.top, selectedEditOption == .filters ? 0 : 10)
        }
        .padding(.top, selectedEditOption == .filters ? 12 : 16)
        .padding(.horizontal, 10)
        .padding(.bottom, 10)
        .background(
            Color.clear.wallezGlass(in: shape, interactive: true, shadow: 22)
                .environment(\.colorScheme, .dark)
        )
        .wallezChromeStroke(in: shape)
        .clipShape(shape)
        .animation(.spring(response: 0.34, dampingFraction: 0.86), value: selectedEditOption)
    }

    private var editOptionsToolbar: some View {
        HStack(spacing: 6) {
            ForEach(EditOption.allCases, id: \.self) { option in
                EditDockButton(
                    option: option,
                    isSelected: selectedEditOption == option,
                    theme: theme,
                    isLocked: isPremiumFeature(option)
                ) {
                    if isPremiumFeature(option) {
                        showPremiumUpgradeDialog = true
                    } else {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                            selectedEditOption = option
                        }
                    }
                }
            }
        }
    }

    // MARK: - Edit Sections
    
    private var filtersSection: some View {
        VStack(spacing: 2) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 6) {
                    ForEach(WallpaperFilter.allCases, id: \.self) { filter in
                        FilterButton(
                            filter: filter,
                            isSelected: filter == selectedFilter,
                            image: originalImage,
                            wallpaperId: wallpaper.id,
                            action: {
                                handleFilterSelection(filter)
                            },
                            onLockedTap: {
                                showPremiumUpgradeDialog = true
                            }
                        )
                        .frame(width: 72, height: 128)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 8)
            }
            .frame(height: 140)
        }
    }
    
    private func adjustmentSliderSection(
        title: String,
        icon: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        defaultValue: Double
    ) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(WallezBrand.accentGradient)
                    .frame(width: 28, height: 28)

                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(1)

                Text("\(Int(value.wrappedValue.rounded()))")
                    .font(.system(size: 14, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(.white.opacity(0.74))
                    .contentTransition(.numericText())

                Spacer()
                
                Button {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                        value.wrappedValue = defaultValue
                        applyAdjustments()
                    }
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.82))
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
            }
            
            CustomSlider(
                value: value,
                range: range,
                theme: theme,
                defaultValue: defaultValue
            ) {
                applyAdjustments()
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 2)
        .padding(.bottom, 10)
        .frame(height: 108)
    }
    
    // MARK: - Filter Handling
    
    private func handleFilterSelection(_ filter: WallpaperFilter) {
        let isUnlocked = filterLockManager.isFilterUnlocked(filter, for: wallpaper.id)
        
        if !isUnlocked {
            showPremiumUpgradeDialog = true
            return
        }
        
        if selectedFilter == filter {
            selectedFilter = .noFilter
            renderPreview()
        } else {
            selectedFilter = filter
            renderPreview()
        }
    }
    
    // MARK: - Filter Application
    private func applyFilter(_ filter: WallpaperFilter) {
        selectedFilter = filter
        renderPreview()
    }
    
    // MARK: - Photo Library Access
    private func downloadEditedWallpaper() {
        let imageToSave = displayImage
        
        // Show interstitial ad before downloading edited wallpaper (for non-premium users)
        adManager.showInterstitialAd {
            self.proceedWithDownload(imageToSave)
        }
    }
    
    private func proceedWithDownload(_ imageToSave: UIImage) {
        // Apply any final transformations if needed
        let finalImage = applyFinalTransformations(to: imageToSave)
        
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        switch status {
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                if status == .authorized {
                    self.saveToPhotos(finalImage)
                }
            }
        case .authorized, .limited:
            saveToPhotos(finalImage)
        default:
            toastManager.showErrorToast(message: "Please enable Photos access in Settings")
        }
    }
    
    private func applyFinalTransformations(to image: UIImage) -> UIImage {
        image
    }
    
    private func saveToPhotos(_ image: UIImage) {
        // Convert WebP or any format to JPEG for iOS compatibility
        guard let jpegData = image.jpegData(compressionQuality: 0.95),
              let jpegImage = UIImage(data: jpegData) else {
            DispatchQueue.main.async {
                toastManager.showErrorToast(message: "Failed to convert image format")
            }
            return
        }
        
        print("📱 [DOWNLOAD] Successfully converted edited wallpaper to JPEG format")
        
        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: jpegImage)
        } completionHandler: { success, error in
            DispatchQueue.main.async {
                if success {
                    toastManager.showSuccessToast(message: "Saved to Photos")
                } else {
                    toastManager.showErrorToast(message: "Failed to save wallpaper")
                }
            }
        }
    }
    
    private func saveWallpaper() {
        toastManager.showInfoToast(message: "Saving wallpaper...")
        // ... rest of save logic
    }
    
    private func showError(_ message: String) {
        toastManager.showErrorToast(message: message)
    }
    
    // MARK: - Computed Properties
    
    private var displayImage: UIImage {
        return processedImage ?? originalImage
    }

    private var hasEdits: Bool {
        selectedFilter != .noFilter ||
        brightness != 0.0 ||
        contrast != 0.0 ||
        saturation != 0.0 ||
        blurAmount != 0.0
    }
    
    // MARK: - Image Processing Methods
    
    private func applyAdjustments() {
        renderPreview(debounce: true)
    }
    
    private func resetAllFilters() {
        renderTask?.cancel()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
            selectedFilter = .noFilter
            processedImage = nil
            brightness = 0.0
            contrast = 0.0
            saturation = 0.0
            blurAmount = 0.0
            isProcessing = false
        }
    }

    private func binding(for option: EditOption) -> Binding<Double> {
        switch option {
        case .filters:
            return .constant(0)
        case .brightness:
            return $brightness
        case .contrast:
            return $contrast
        case .saturation:
            return $saturation
        case .blur:
            return $blurAmount
        }
    }

    private func renderPreview(debounce: Bool = false) {
        renderTask?.cancel()

        let filter = selectedFilter
        let brightness = brightness
        let contrast = contrast
        let saturation = saturation
        let blurAmount = blurAmount
        let originalImage = originalImage

        guard filter != .noFilter ||
              brightness != 0.0 ||
              contrast != 0.0 ||
              saturation != 0.0 ||
              blurAmount != 0.0 else {
            processedImage = nil
            isProcessing = false
            return
        }

        if !debounce {
            isProcessing = true
        }
        renderTask = Task {
            if debounce {
                try? await Task.sleep(nanoseconds: 70_000_000)
            }
            guard !Task.isCancelled else { return }

            await MainActor.run {
                self.isProcessing = true
            }

            let image = await Task.detached(priority: .userInitiated) {
                Self.renderImage(
                    originalImage: originalImage,
                    filter: filter,
                    brightness: brightness,
                    contrast: contrast,
                    saturation: saturation,
                    blurAmount: blurAmount
                )
            }.value

            guard !Task.isCancelled else { return }

            await MainActor.run {
                self.processedImage = image
                self.isProcessing = false
            }
        }
    }

    nonisolated private static func renderImage(
        originalImage: UIImage,
        filter: WallpaperFilter,
        brightness: Double,
        contrast: Double,
        saturation: Double,
        blurAmount: Double
    ) -> UIImage? {
        let context = CIContext(options: [
            .useSoftwareRenderer: false,
            .priorityRequestLow: false,
            .workingColorSpace: CGColorSpaceCreateDeviceRGB()
        ])

        guard var ciImage = CIImage(image: originalImage) else {
            return originalImage
        }

        let originalExtent = ciImage.extent

        if filter != .noFilter,
           let filtered = filter.apply(to: ciImage, context: context),
           let filteredCIImage = CIImage(image: filtered) {
            ciImage = filteredCIImage
        }

        if brightness != 0.0 || contrast != 0.0 || saturation != 0.0 {
            let colorControls = CIFilter.colorControls()
            colorControls.inputImage = ciImage
            colorControls.brightness = Float(brightness / 100)
            colorControls.contrast = Float(max(0, 1 + (contrast / 100)))
            colorControls.saturation = Float(max(0, 1 + (saturation / 100)))

            if let output = colorControls.outputImage {
                ciImage = output
            }
        }

        if blurAmount > 0.0 {
            let clamp = CIFilter.affineClamp()
            clamp.inputImage = ciImage
            clamp.transform = .identity

            let blur = CIFilter.gaussianBlur()
            blur.inputImage = clamp.outputImage ?? ciImage
            blur.radius = Float(blurAmount / 5)

            if let output = blur.outputImage?.cropped(to: originalExtent) {
                ciImage = output
            }
        }

        guard let cgImage = context.createCGImage(ciImage, from: originalExtent) else {
            return originalImage
        }

        return UIImage(
            cgImage: cgImage,
            scale: originalImage.scale,
            orientation: originalImage.imageOrientation
        )
    }
}

// MARK: - Premium Upgrade Dialog
struct PremiumUpgradeDialog: View {
    @Binding var isPresented: Bool
    let wallpaperId: String
    @Binding var unlockedFeatures: Set<EditOption>
    let theme: AppColorScheme
    let onUpgrade: () -> Void
    
    @EnvironmentObject private var filterLockManager: FilterLockManager
    @EnvironmentObject private var adManager: AdManager
    
    @State private var isLoadingAd = false
    
    var body: some View {
        ZStack {
            // Background overlay
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture {
                    isPresented = false
                }
            
            // Dialog content
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(WallezBrand.accentGradient)

                    Text("Premium Feature")
                        .font(.title2.weight(.bold))
                        .foregroundColor(theme.onSurface)

                    Text("Unlock advanced editing tools and filters")
                        .font(.body)
                        .foregroundColor(theme.onSurface.opacity(0.7))
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 14) {
                    Button {
                        isPresented = false
                        DispatchQueue.main.async {
                            onUpgrade()
                        }
                    } label: {
                        HStack {
                            Image(systemName: "crown.fill")
                                .font(.title3)
                            Text("Upgrade to Premium")
                                .font(.headline.weight(.semibold))
                        }
                        .foregroundStyle(WallezBrand.onAccent)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Capsule().fill(WallezBrand.accentGradient))
                        .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button {
                        watchAdToUnlock()
                    } label: {
                        HStack {
                            if isLoadingAd {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: theme.onSurface))
                                    .scaleEffect(0.8)
                            } else {
                                Image(systemName: "play.rectangle.fill")
                                    .font(.title3)
                            }
                            Text("Watch Ad to Unlock")
                                .font(.headline.weight(.medium))
                        }
                        .foregroundStyle(theme.onSurface)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.clear.wallezGlass(in: Capsule(), shadow: 8))
                        .wallezChromeStroke(in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoadingAd)

                    Button {
                        isPresented = false
                    } label: {
                        Text("Cancel")
                            .font(.callout.weight(.medium))
                            .foregroundColor(theme.onSurface.opacity(0.6))
                            .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(24)
            .background(
                Color.clear.wallezGlass(
                    in: RoundedRectangle(cornerRadius: 28, style: .continuous),
                    shadow: 20
                )
            )
            .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .padding(.horizontal, 32)
        }
    }
    
    private func watchAdToUnlock() {
        isLoadingAd = true
        
        adManager.showRewardAd { success in
            isLoadingAd = false
            if success {
                // Unlock all filters for this wallpaper
                filterLockManager.unlockAllFiltersForWallpaper(wallpaperId)
                
                // Unlock all premium editing features for this session
                let allPremiumOptions: Set<EditOption> = [.brightness, .contrast, .saturation, .blur]
                unlockedFeatures.formUnion(allPremiumOptions)
                
                isPresented = false
            }
        }
    }
}

// MARK: - Supporting UI Components

struct LockedFeatureOverlay: View {
    let theme: AppColorScheme
    let onTap: () -> Void
    
    var body: some View {
        Rectangle()
            .fill(Color.black.opacity(0.6))
            .overlay(
                VStack(spacing: 16) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 40, weight: .medium))
                        .foregroundColor(.white)
                    
                    VStack(spacing: 8) {
                        Text("Premium Feature")
                            .font(.title2.weight(.bold))
                            .foregroundColor(.white)
                        
                        Text("Unlock advanced editing tools")
                            .font(.callout)
                            .foregroundColor(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                        
                        Text("TAP TO UNLOCK")
                            .font(.caption.weight(.bold))
                            .foregroundColor(.white)
                            .padding(.top, 8)
                    }
                }
            )
            .onTapGesture {
                onTap()
            }
    }
}

struct EditDockButton: View {
    let option: EditOption
    let isSelected: Bool
    let theme: AppColorScheme
    let isLocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(isSelected ? AnyShapeStyle(WallezBrand.accentGradient) : AnyShapeStyle(theme.surfaceVariant.opacity(0.22)))
                    .overlay(
                        Circle()
                            .stroke(
                                isSelected ? AnyShapeStyle(Color.white.opacity(0.36)) : AnyShapeStyle(theme.onSurface.opacity(0.16)),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: WallezBrand.accentStops[1].opacity(isSelected ? 0.34 : 0), radius: isSelected ? 13 : 4, y: isSelected ? 6 : 2)

                Image(systemName: option.icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isSelected ? WallezBrand.onAccent : Color.white.opacity(isLocked ? 0.42 : 0.88))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)

                if isLocked {
                    Circle()
                        .fill(Color.black.opacity(0.48))
                        .overlay(
                            Image(systemName: "lock.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color.white)
                        )
                }
            }
            .frame(width: 56, height: 56)
            .frame(maxWidth: .infinity)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.24, dampingFraction: 0.78), value: isSelected)
        .animation(.easeInOut(duration: 0.18), value: isLocked)
    }
}

struct EditOptionButton: View {
    let option: EditOption
    let isSelected: Bool
    let theme: AppColorScheme
    let isLocked: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                // Circular container
                ZStack {
                    Group {
                        if isSelected {
                            Circle()
                                .fill(WallezBrand.accentGradient)
                                .shadow(color: WallezBrand.accentStops[1].opacity(0.35), radius: 8, y: 4)
                        } else {
                            Color.clear
                                .wallezGlass(in: Circle(), shadow: 6)
                                .wallezChromeStroke(in: Circle())
                        }
                    }
                    .frame(width: 54, height: 54)
                    .opacity(isLocked ? 0.5 : 1.0)

                    Image(systemName: option.icon)
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(isSelected ? WallezBrand.onAccent : theme.onSurface)
                        .opacity(isLocked ? 0.7 : 1.0)
                    
                    // Lock overlay for locked features
                    if isLocked {
                        Circle()
                            .fill(Color.black.opacity(0.4))
                            .frame(width: 54, height: 54)
                            .overlay(
                                Image(systemName: "lock.fill")
                                    .font(.body.weight(.semibold))
                                    .foregroundColor(.white)
                            )
                    }
                }
                
                Text(option.rawValue)
                    .font(.caption2.weight(.medium))
                    .foregroundColor(isLocked ? theme.onSurface.opacity(0.6) : theme.onSurface)
                    .lineLimit(1)
                    .frame(width: 58)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .scaleEffect(isSelected ? 1.02 : 1.0)
        .animation(.easeInOut(duration: 0.2), value: isSelected)
    }
}

// Locked Adjustment View Component
struct LockedAdjustmentView: View {
    let title: String
    let icon: String
    let theme: AppColorScheme
    let onTap: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(theme.surfaceVariant.opacity(0.6))
                    .frame(width: 120, height: 120)
                
                // Lock overlay
                Circle()
                    .fill(Color.black.opacity(0.4))
                    .frame(width: 120, height: 120)
                    .overlay(
                        VStack(spacing: 8) {
                            Image(systemName: icon)
                                .font(.title)
                                .foregroundColor(.white.opacity(0.7))
                            
                            Image(systemName: "lock.fill")
                                .font(.title2)
                                .foregroundColor(.white)
                            
                            Text("TAP")
                                .font(.caption.weight(.bold))
                                .foregroundColor(.white)
                                .opacity(0.9)
                        }
                    )
            }
            .onTapGesture {
                onTap()
            }
            
            VStack(spacing: 4) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(theme.onSurface)
                
                Text("Premium Feature")
                    .font(.caption)
                    .foregroundColor(theme.onSurface.opacity(0.6))
            }
        }
        .padding(.vertical, 20)
    }
}

struct CustomSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let theme: AppColorScheme
    let defaultValue: Double
    let onEditingChanged: () -> Void
    
    private var sliderBinding: Binding<Double> {
        Binding(
            get: { value },
            set: { newValue in
                value = newValue
                onEditingChanged()
            }
        )
    }

    private var displayValue: Int {
        Int(value.rounded())
    }

    private var minValue: Int {
        Int(range.lowerBound.rounded())
    }

    private var maxValue: Int {
        Int(range.upperBound.rounded())
    }
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("\(minValue)")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.54))
                
                Spacer()
                
                Text("\(displayValue)")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(displayValue == Int(defaultValue.rounded()) ? .white.opacity(0.74) : .white)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .frame(minWidth: 52)
                
                Spacer()
                
                Text("\(maxValue)")
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.54))
            }
            
            Slider(
                value: sliderBinding,
                in: range
            )
            .tint(.white)
        }
    }
}

struct FlipButton: View {
    let title: String
    let icon: String
    let isActive: Bool
    let theme: AppColorScheme
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title)
                    .foregroundColor(isActive ? WallezBrand.onAccent : theme.onSurface)
                
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundColor(isActive ? WallezBrand.onAccent : theme.onSurface)
            }
            .frame(width: 100, height: 80)
            .background {
                if isActive {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(WallezBrand.accentGradient)
                } else {
                    Color.clear
                        .wallezGlass(in: RoundedRectangle(cornerRadius: 16, style: .continuous), shadow: 6)
                        .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct RotateButton: View {
    let icon: String
    let theme: AppColorScheme
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title)
                .foregroundStyle(WallezBrand.onAccent)
                .frame(width: 60, height: 60)
                .background(Circle().fill(WallezBrand.accentGradient))
                .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1))
                .shadow(color: WallezBrand.accentStops[1].opacity(0.35), radius: 8, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - UIImage Extensions for Transformations

extension UIImage {
    func rotated(by degrees: Double) -> UIImage {
        let radians = degrees * .pi / 180.0
        let rotatedSize = CGRect(origin: .zero, size: size)
            .applying(CGAffineTransform(rotationAngle: radians))
            .integral.size
        
        UIGraphicsBeginImageContextWithOptions(rotatedSize, false, scale)
        if let context = UIGraphicsGetCurrentContext() {
            let origin = CGPoint(x: rotatedSize.width / 2, y: rotatedSize.height / 2)
            context.translateBy(x: origin.x, y: origin.y)
            context.rotate(by: radians)
            draw(in: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
        }
        
        let rotatedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return rotatedImage ?? self
    }
    
    func flipped(horizontally: Bool, vertically: Bool) -> UIImage {
        guard horizontally || vertically else { return self }
        
        UIGraphicsBeginImageContextWithOptions(size, false, scale)
        if let context = UIGraphicsGetCurrentContext() {
            var transform = CGAffineTransform.identity
            
            if horizontally {
                transform = transform.scaledBy(x: -1, y: 1)
                transform = transform.translatedBy(x: -size.width, y: 0)
            }
            
            if vertically {
                transform = transform.scaledBy(x: 1, y: -1)
                transform = transform.translatedBy(x: 0, y: -size.height)
            }
            
            context.concatenate(transform)
            draw(at: .zero)
        }
        
        let flippedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return flippedImage ?? self
    }
}
