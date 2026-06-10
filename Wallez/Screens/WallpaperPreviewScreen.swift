import SwiftUI
import Combine

struct WallpaperPreviewScreen: View {
    let wallpaper: Wallpaper
    @Binding var isPresented: Bool
    @State private var previewMode: PreviewMode = .lockScreen
    @State private var wallpaperImage: UIImage?
    @State private var useLightForeground = true
    @State private var isLoading = true
    @State private var dragOffset: CGFloat = 0
    @State private var currentTime = Date()
    @State private var timerCancellable: AnyCancellable?
    @State private var safeAreaTop: CGFloat = 0

    enum PreviewMode: String, CaseIterable {
        case lockScreen = "Lock"
        case homeScreen = "Home"
    }

    var body: some View {
        ZStack {
            previewWallpaperLayer

            GeometryReader { geometry in
                VStack(spacing: 0) {
                    topChrome

                    ZStack {
                        if !isLoading {
                            Group {
                                switch previewMode {
                                case .lockScreen:
                                    lockScreenContent
                                case .homeScreen:
                                    homeScreenContent(screenWidth: geometry.size.width)
                                }
                            }
                            .id(previewMode)
                            .transition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .background(Color.black)
        .ignoresSafeArea()
        .offset(y: max(0, dragOffset))
        .gesture(dismissDragGesture)
        .onAppear {
            safeAreaTop = WallezApp.getKeyWindow()?.safeAreaInsets.top ?? 0
            loadWallpaperImage()
            timerCancellable = Timer.publish(every: 30, on: .main, in: .common)
                .autoconnect()
                .sink { currentTime = $0 }
        }
        .onDisappear {
            timerCancellable?.cancel()
            timerCancellable = nil
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var previewWallpaperLayer: some View {
        Color.black.ignoresSafeArea()

        if let wallpaperImage {
            Image(uiImage: wallpaperImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(
                    width: UIScreen.main.bounds.width,
                    height: UIScreen.main.bounds.height
                )
                .clipped()
                .ignoresSafeArea()
        } else if isLoading {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                .scaleEffect(1.35)
        }
    }

    private var topChrome: some View {
        HStack(spacing: 12) {
            WallezDetailGlassButton(systemName: "xmark") {
                withAnimation(.easeInOut(duration: 0.35)) { isPresented = false }
            }

            Spacer(minLength: 8)

            PreviewModeToggle(selection: $previewMode)
                .fixedSize()
        }
        .padding(.horizontal, 24)
        .padding(.top, safeAreaTop + 16)
        .padding(.bottom, 10)
    }

    private var lockScreenContent: some View {
        VStack(spacing: 12) {
            LockScreenClockView(date: currentTime, useLightForeground: useLightForeground)
                .padding(.top, 8)
                .padding(.horizontal, 24)

            PreviewLockWidgetImage()
                .padding(.horizontal, 20)

            Spacer()

            HStack {
                previewShortcut(symbol: "flashlight.off.fill")
                Spacer()
                previewShortcut(symbol: "camera.fill")
            }
            .padding(.horizontal, 44)
            .padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func previewShortcut(symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .regular))
            .foregroundStyle(useLightForeground ? .white : Color(white: 0.12))
            .frame(width: 52, height: 52)
            .background(
                Color.clear.wallezGlass(in: Circle(), shadow: 8)
                    .environment(\.colorScheme, .dark)
            )
            .wallezChromeStroke(in: Circle())
    }

    private func homeScreenContent(screenWidth: CGFloat) -> some View {
        let gridSize = PreviewChromeAssets.gridItemSize(screenWidth: screenWidth)
        let iconSide = PreviewChromeAssets.iconGraphicSide(screenWidth: screenWidth)

        return VStack(spacing: 0) {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 4),
                spacing: 12
            ) {
                ForEach(PreviewChromeAssets.homeIcons, id: \.self) { assetName in
                    PreviewHomeIconCell(
                        name: assetName,
                        width: gridSize.width,
                        height: gridSize.height
                    )
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 2)

            Spacer(minLength: 8)

            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Circle()
                        .fill(index == 0 ? homeChromeDotColor : homeChromeDotColor.opacity(0.35))
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.bottom, 8)

            homePreviewSearchPill
                .padding(.bottom, 10)

            HStack(spacing: 20) {
                ForEach(PreviewChromeAssets.dockIcons, id: \.self) { assetName in
                    PreviewDockIconCell(name: assetName, side: iconSide)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 11)
            .frame(maxWidth: .infinity)
            .background(
                Color.clear.wallezGlass(
                    in: RoundedRectangle(cornerRadius: 34, style: .continuous),
                    shadow: 12
                )
                .environment(\.colorScheme, .dark)
            )
            .wallezChromeStroke(in: RoundedRectangle(cornerRadius: 34, style: .continuous))
            .padding(.horizontal, 14)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var homePreviewSearchPill: some View {
        HStack(spacing: 5) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .medium))
            Text("Search")
                .font(.system(size: 14, weight: .medium))
        }
        .foregroundStyle(homeChromeLabelColor)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .glassPill(shape: Capsule())
        .wallezChromeStroke(in: Capsule())
        .environment(\.colorScheme, .dark)
    }

    private var homeChromeLabelColor: Color {
        useLightForeground ? Color.white.opacity(0.92) : Color(white: 0.12)
    }

    private var homeChromeDotColor: Color {
        useLightForeground ? .white : Color(white: 0.15)
    }

    private var dismissDragGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                if value.translation.height > 0 { dragOffset = value.translation.height }
            }
            .onEnded { value in
                if value.translation.height > 100 {
                    withAnimation(.easeOut(duration: 0.25)) { isPresented = false }
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) { dragOffset = 0 }
                }
            }
    }

    private func loadWallpaperImage() {
        isLoading = true
        Task {
            let image = await WallpaperImageLoader.load(from: wallpaper.imageUrl)
            await MainActor.run {
                guard let image else {
                    isLoading = false
                    return
                }
                applyLoadedImage(image)
            }
        }
    }

    private func applyLoadedImage(_ image: UIImage) {
        let lightForeground = WallpaperLuminance.prefersLightForeground(in: image)
        wallpaperImage = image
        useLightForeground = lightForeground
        isLoading = false
    }
}
