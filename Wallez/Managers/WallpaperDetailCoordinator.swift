import SwiftUI

/// Presents wallpaper detail as a root overlay for entries that are not backed by
/// a local `fullScreenCover` (for example banners and Search recommendations).
@MainActor
final class WallpaperDetailCoordinator: ObservableObject {
    static let shared = WallpaperDetailCoordinator()

    struct Presentation: Identifiable {
        let id: String
        let wallpaper: Wallpaper
        let wallpapers: [Wallpaper]?
        let currentIndex: Int?
        let sourceID: String?
    }

    @Published private(set) var active: Presentation?
    @Published private(set) var isDismissing = false
    private var dismissTask: Task<Void, Never>?

    private init() {}

    func present(
        wallpaper: Wallpaper,
        wallpapers: [Wallpaper]? = nil,
        currentIndex: Int? = nil,
        sourceID: String? = nil
    ) {
        dismissTask?.cancel()
        isDismissing = false
        withAnimation(.easeOut(duration: 0.18)) {
            active = Presentation(
                id: wallpaper.id,
                wallpaper: wallpaper,
                wallpapers: wallpapers,
                currentIndex: currentIndex,
                sourceID: sourceID
            )
        }
    }

    func dismiss() {
        guard active != nil else { return }
        dismissTask?.cancel()
        withAnimation(.easeOut(duration: 0.16)) {
            isDismissing = true
        }
        dismissTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 160_000_000)
            guard !Task.isCancelled else { return }
            active = nil
            isDismissing = false
        }
    }

    var isPresenting: Bool { active != nil && !isDismissing }
}

private struct WallpaperHeroNamespaceKey: EnvironmentKey {
    static let defaultValue: Namespace.ID? = nil
}

extension EnvironmentValues {
    var wallpaperHeroNamespace: Namespace.ID? {
        get { self[WallpaperHeroNamespaceKey.self] }
        set { self[WallpaperHeroNamespaceKey.self] = newValue }
    }
}

enum WallpaperHeroID {
    static func image(_ wallpaperID: String) -> String { "wallpaperHero-\(wallpaperID)" }
}

struct WallpaperHeroMatched: ViewModifier {
    let wallpaperID: String
    let namespace: Namespace.ID?
    let sourceID: String?
    let isSource: Bool

    func body(content: Content) -> some View {
        content
    }
}

extension View {
    func wallpaperHeroMatched(
        id wallpaperID: String,
        namespace: Namespace.ID?,
        sourceID: String? = nil,
        isSource: Bool = true
    ) -> some View {
        modifier(
            WallpaperHeroMatched(
                wallpaperID: wallpaperID,
                namespace: namespace,
                sourceID: sourceID,
                isSource: isSource
            )
        )
    }
}
