import SwiftUI

enum WallpaperCardStyle {
    case standard
    case editorial
    case explore
}

struct WallpaperCard: View {
    let wallpaper: Wallpaper
    let wallpapers: [Wallpaper]?
    let currentIndex: Int?
    var style: WallpaperCardStyle = .editorial
    var fixedItemWidth: CGFloat? = nil
    var fixedImageHeight: CGFloat? = nil
    @EnvironmentObject private var userManager: UserManager
    @Environment(\.appTheme) private var theme
    @Environment(\.wallpaperHeroNamespace) private var heroNamespace
    @State private var showDetail = false
    // Guards against the card tap firing when the favorite button was tapped.
    @State private var favoriteJustTapped = false
    @State private var isFavorite = false
    // Heart icon bounce scale on favorite toggle.
    @State private var heartScale: CGFloat = 1.0
    // Toggles to fire a heart particle burst when a wallpaper is favorited.
    @State private var heartBurst = false
    // Brief zoom-in pop on tap before opening the detail screen.
    @State private var tapScale: CGFloat = 1.0
    private let heroSourceID = UUID().uuidString

    init(
        wallpaper: Wallpaper,
        wallpapers: [Wallpaper]? = nil,
        currentIndex: Int? = nil,
        style: WallpaperCardStyle = .editorial,
        fixedItemWidth: CGFloat? = nil,
        fixedImageHeight: CGFloat? = nil
    ) {
        self.wallpaper = wallpaper
        self.wallpapers = wallpapers
        self.currentIndex = currentIndex
        self.style = style
        self.fixedItemWidth = fixedItemWidth
        self.fixedImageHeight = fixedImageHeight
    }

    private var itemWidth: CGFloat {
        if let fixedItemWidth { return fixedItemWidth }
        let screenWidth = UIScreen.main.bounds.width
        let horizontalSpacing: CGFloat = 12
        let interItemSpacing: CGFloat = 8
        return (screenWidth - (horizontalSpacing * 2) - interItemSpacing) / 2
    }

    private var imageWidth: CGFloat {
        style == .standard ? itemWidth - 16 : itemWidth
    }

    private var imageHeight: CGFloat {
        if let fixedImageHeight { return fixedImageHeight }
        switch style {
        case .explore:
            return currentIndex.map { $0 % 2 == 0 ? 250 : 210 } ?? 230
        case .editorial:
            return 257
        case .standard:
            return 257
        }
    }

    private var isProLocked: Bool {
        ProAccessManager.shouldShowLock(for: wallpaper, isPremium: userManager.isPremium)
    }

    var body: some View {
        Group {
            if style == .editorial {
                editorialCardContent
            } else if style == .explore {
                exploreCardContent
            } else {
                cardContent
            }
        }
            .contentShape(RoundedRectangle(cornerRadius: 24))
            .scaleEffect(tapScale)
            .onTapGesture {
                if favoriteJustTapped {
                    favoriteJustTapped = false
                    return
                }
                if heroNamespace != nil {
                    WallpaperDetailCoordinator.shared.present(
                        wallpaper: wallpaper,
                        wallpapers: wallpapers,
                        currentIndex: currentIndex,
                        sourceID: heroSourceID
                    )
                } else {
                    withAnimation(.easeOut(duration: 0.13)) { tapScale = 1.06 }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.13) {
                        showDetail = true
                        withAnimation(.easeOut(duration: 0.2)) { tapScale = 1.0 }
                    }
                }
            }
            .frame(width: itemWidth)
        .onAppear {
            isFavorite = FavoritesManager.shared.isFavorite(wallpaper.id)
        }
        .onReceive(NotificationCenter.default.publisher(for: .wallpaperFavoriteDidChange)) { note in
            guard let changedId = note.userInfo?["wallpaperId"] as? String,
                  changedId == wallpaper.id else { return }
            isFavorite = FavoritesManager.shared.isFavorite(wallpaper.id)
        }
        // Heart settle: after bouncing to 1.3, spring back to 1.0 automatically.
        .onChange(of: heartScale) { val in
            if val == 1.3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                    heartScale = 1.0
                }
            }
        }
        .fullScreenCover(isPresented: $showDetail) {
            WallpaperDetailScreen(
                wallpaper: wallpaper,
                isPresented: $showDetail,
                wallpapers: wallpapers,
                currentIndex: currentIndex
            )
        }
    }

    private var thumbnailURL: URL? {
        URL(string: wallpaper.thumbnail.isEmpty ? wallpaper.imageUrl : wallpaper.thumbnail)
    }

    @ViewBuilder
    private func cardHeroImage<Content: View>(_ content: Content) -> some View {
        content
            .id(wallpaper.id)
            .wallpaperHeroMatched(id: wallpaper.id, namespace: heroNamespace, sourceID: heroSourceID)
    }

    @ViewBuilder
    private func wallpaperThumbnail<Content: View>(
        @ViewBuilder content: @escaping (AsyncImagePhase) -> Content
    ) -> some View {
        CachedAsyncImage(url: thumbnailURL, content: content)
            .id(thumbnailURL?.absoluteString ?? wallpaper.id)
    }

    private var cardContent: some View {
        VStack(spacing: 0) {
                // Image
                wallpaperThumbnail { phase in
                    switch phase {
                    case .empty:
                        Rectangle()
                            .fill(theme.surfaceVariant)
                            .overlay(
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: theme.primary))
                                    .scaleEffect(0.8)
                            )
                            .frame(width: imageWidth, height: imageHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: imageWidth, height: imageHeight)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    case .failure:
                        Rectangle()
                            .fill(theme.surfaceVariant)
                            .overlay(
                                Image(systemName: "photo")
                                    .font(.title)
                                    .foregroundColor(theme.onSurfaceVariant)
                            )
                            .frame(width: imageWidth, height: imageHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    @unknown default:
                        EmptyView()
                    }
                }
                .frame(width: imageWidth, height: imageHeight)
                .padding(.top, 10)
                .overlay {
                    if isProLocked {
                        ProLockOverlay()
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                    }
                }
                .overlay(alignment: .topLeading) {
                    if wallpaper.isChrono {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(6)
                            .background(Circle().fill(Color.teal.opacity(0.85)))
                            .padding(8)
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if wallpaper.requiresPro {
                        ProCollectionBadge(compact: true)
                            .padding(8)
                    }
                }

                // Title row with heart — both vertically centered
                HStack(spacing: 8) {
                    Text(wallpaper.wallpaperName)
                        .font(.headline)
                        .fontWeight(.medium)
                        .foregroundColor(theme.onSurface)
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Button {
                        favoriteJustTapped = true
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        heartScale = 1.3
                        toggleFavorite()
                    } label: {
                        Image(systemName: isFavorite ? "heart.fill" : "heart")
                            .font(.system(size: 18))
                            .foregroundColor(isFavorite ? .red : theme.onSurfaceVariant)
                            .scaleEffect(heartScale)
                            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: heartScale)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.leading, 12)
                .padding(.trailing, 4)
                .padding(.vertical, 4)
            }
            .background(theme.surface)
            .wallpaperCardChrome(cornerRadius: 24)
    }

    private var editorialCardContent: some View {
        ZStack(alignment: .bottomTrailing) {
            cardHeroImage(
                wallpaperThumbnail { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        theme.surfaceVariant
                    }
                }
            )
            .frame(width: itemWidth, height: imageHeight)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

            LinearGradient(
                colors: [.clear, .black.opacity(0.45)],
                startPoint: .center,
                endPoint: .bottom
            )

            Button {
                favoriteJustTapped = true
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                heartScale = 1.3
                toggleFavorite()
            } label: {
                editorialHeartIcon
            }
            .buttonStyle(.plain)
            .padding(10)
        }
        .frame(width: itemWidth, height: imageHeight)
        .wallpaperCardChrome(cornerRadius: 22)
        .overlay {
            if isProLocked {
                ProLockOverlay()
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        }
    }

    private var exploreCardContent: some View {
        ZStack(alignment: .bottomTrailing) {
            cardHeroImage(
                wallpaperThumbnail { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    case .empty:
                        theme.surfaceVariant
                            .overlay(ProgressView().tint(BackdropDesign.purple))
                    default:
                        theme.surfaceVariant
                    }
                }
            )
            .frame(width: itemWidth, height: imageHeight)
            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))

            if isProLocked {
                ProLockOverlay()
            }
        }
        .frame(width: itemWidth, height: imageHeight)
        .wallpaperCardChrome(cornerRadius: 26)
        .overlay(alignment: .topLeading) {
            Image(systemName: wallpaper.isChrono ? "clock.fill" : "square.stack.3d.up")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .padding(7)
                .background(Circle().fill(.black.opacity(0.35)))
                .padding(10)
        }
        .overlay(alignment: .bottomTrailing) {
            Button {
                favoriteJustTapped = true
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                heartScale = 1.3
                toggleFavorite()
            } label: {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(isFavorite ? .red : BackdropDesign.purple)
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(.white))
                    .scaleEffect(heartScale)
                    .animation(.spring(response: 0.3, dampingFraction: 0.5), value: heartScale)
            }
            .buttonStyle(.plain)
            .padding(10)
        }
    }

    private var editorialHeartIcon: some View {
        Image(systemName: isFavorite ? "heart.fill" : "heart")
            .symbolRenderingMode(.monochrome)
            .font(.system(size: 22, weight: .semibold))
            .foregroundStyle(isFavorite ? Color.red : Color.white)
            .scaleEffect(heartScale)
            .animation(.spring(response: 0.3, dampingFraction: 0.5), value: heartScale)
            .frame(width: 44, height: 44)
            .glassPill(shape: Circle())
            .overlay(HeartBurstView(trigger: heartBurst))
    }

    private func toggleFavorite() {
        let isAdded = FavoritesManager.shared.toggleFavorite(wallpaper: wallpaper)
        isFavorite = FavoritesManager.shared.isFavorite(wallpaper.id)
        if isAdded { heartBurst.toggle() }
        ToastManager.shared.showFavoriteToast(wallpaperName: wallpaper.wallpaperName, isAdded: isAdded)
    }
}

// Press feedback: subtle opacity change instead of scale to avoid
// "pressed" feeling during tab swipe gestures. Scale effects are
// too visible when a DragGesture on the parent triggers simultaneously.
private struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.85 : 1.0)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
