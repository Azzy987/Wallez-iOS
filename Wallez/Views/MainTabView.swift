import SwiftUI

// MARK: - Main Tab View

struct MainTabView: View {
    @Environment(\.appTheme) private var theme
    @Namespace private var wallpaperHeroNamespace
    @ObservedObject private var detailCoordinator = WallpaperDetailCoordinator.shared
    @State private var selectedTab = 0
    @State private var showSettings = false
    @State private var showSearch = false
    @State private var showPremium = false
    @State private var showDrawer = false
    @State private var showRecentlyViewed = false
    @State private var showPrivacyPolicy = false
    @StateObject private var tabManager = TabManager.shared
    @StateObject private var toastManager = ToastManager.shared
    @StateObject private var themeManager = ThemeManager.shared
    @StateObject private var tabBarVisibility = TabBarVisibilityManager.shared
    @StateObject private var settingsViewModel = SettingsViewModel()

    var body: some View {
        ZStack(alignment: .bottom) {
            WallezBackgroundView()

            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            floatingNavOverlay

            WallezDrawer(
                isPresented: $showDrawer,
                onSettings: { showSettings = true },
                onRecentlyViewed: { showRecentlyViewed = true },
                onPremium: { showPremium = true },
                onRateApp: { settingsViewModel.openAppStoreForRating() },
                onShareApp: { settingsViewModel.shareApp() },
                onPrivacyPolicy: { showPrivacyPolicy = true }
            )
            .zIndex(30)

            if showRecentlyViewed {
                RecentlyViewedScreen(onDismiss: { showRecentlyViewed = false })
                    .transition(.move(edge: .trailing))
                    .zIndex(25)
            }

            if let presentation = detailCoordinator.active, !detailCoordinator.isDismissing {
                WallpaperDetailScreen(
                    wallpaper: presentation.wallpaper,
                    isPresented: Binding(
                        get: { detailCoordinator.isPresenting },
                        set: { if !$0 { detailCoordinator.dismiss() } }
                    ),
                    wallpapers: presentation.wallpapers,
                    currentIndex: presentation.currentIndex,
                    heroNamespace: nil
                )
                .transition(.opacity.combined(with: .scale(scale: 0.985)))
                .zIndex(45)
            }
        }
        .environment(\.appTheme, themeManager.theme)
        .animation(WallezAnimation.pillSpring, value: showRecentlyViewed)
        .animation(.easeOut(duration: 0.18), value: detailCoordinator.isPresenting)
        .onChange(of: selectedTab) { newTab in
            tabManager.setActiveTab(newTab)
            TabBarVisibilityManager.shared.resetForTabSwitch()
        }
        .onChange(of: tabManager.activeTab) { newTab in
            if selectedTab != newTab {
                selectedTab = newTab
            }
        }
        .onAppear {
            tabManager.setActiveTab(selectedTab)
        }
        .fullScreenCover(isPresented: $showSettings) {
            SettingsScreen()
                .environment(\.appTheme, themeManager.theme)
        }
        .overlay {
            if showSearch {
                SearchRevealContainer(isPresented: $showSearch) { close in
                    SearchScreen(onClose: close)
                        .environment(\.appTheme, themeManager.theme)
                }
                .transition(.identity)
                .zIndex(20)
            }
        }
        .fullScreenCover(isPresented: $showPremium) {
            PremiumScreen()
                .environment(\.appTheme, themeManager.theme)
        }
        .sheet(isPresented: $showPrivacyPolicy) {
            PrivacyPolicySheet()
        }
        .overlay(alignment: .bottom) {
            if toastManager.showToast && detailCoordinator.active == nil {
                ToastView(
                    message: toastManager.toastMessage,
                    type: toastManager.toastType,
                    isPresented: $toastManager.showToast,
                    actionLabel: toastManager.actionLabel,
                    action: toastManager.action
                )
                .padding(.bottom, tabBarVisibility.isVisible ? 100 : 24)
            }
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        Group {
            HomeScreenContent(
                onSearch: { showSearch = true },
                onSettings: { showSettings = true },
                onPremium: { showPremium = true },
                onDrawer: { showDrawer = true },
                onRecentlyViewed: { showRecentlyViewed = true },
                onSwitchTab: { tab in
                    selectedTab = tab
                }
            )
            .opacity(selectedTab == 0 ? 1 : 0)
            .allowsHitTesting(selectedTab == 0)
            .environment(\.wallpaperHeroNamespace, nil)

            CategoriesScreenContent(
                onSearch: { showSearch = true },
                onSettings: { showSettings = true },
                onPremium: { showPremium = true },
                onDrawer: { showDrawer = true },
                onRecentlyViewed: { showRecentlyViewed = true }
            )
            .opacity(selectedTab == 1 ? 1 : 0)
            .allowsHitTesting(selectedTab == 1)
            .environment(\.wallpaperHeroNamespace, nil)

            FavoritesScreenContent(
                onSearch: { showSearch = true },
                onSettings: { showSettings = true },
                onPremium: { showPremium = true },
                onDrawer: { showDrawer = true },
                onRecentlyViewed: { showRecentlyViewed = true }
            )
            .opacity(selectedTab == 2 ? 1 : 0)
            .allowsHitTesting(selectedTab == 2)
            .environment(\.wallpaperHeroNamespace, nil)
        }
        .animation(nil, value: selectedTab)
    }

    private var floatingNavOverlay: some View {
        FloatingGlassNavBar(selectedTab: $selectedTab)
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
            .offset(y: tabBarVisibility.isVisible ? 0 : 120)
            .opacity(tabBarVisibility.isVisible ? 1 : 0)
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: tabBarVisibility.isVisible)
    }

}

// MARK: - Tab Swipe Active Environment Key

private struct TabSwipeActiveKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var isTabSwipeActive: Bool {
        get { self[TabSwipeActiveKey.self] }
        set { self[TabSwipeActiveKey.self] = newValue }
    }
}

// MARK: - Tab Manager

class TabManager: ObservableObject {
    static let shared = TabManager()
    @Published var activeTab: Int = 0
    private init() {}

    func setActiveTab(_ tab: Int) { activeTab = tab }
    func isTabActive(_ tab: Int) -> Bool { activeTab == tab }
}

// MARK: - Tab Bar Visibility Manager

class TabBarVisibilityManager: ObservableObject {
    static let shared = TabBarVisibilityManager()
    @Published var isVisible: Bool = true
    private var lastOffset: CGFloat = 0
    private var hasInitialOffset = false
    private var accumulatedDelta: CGFloat = 0
    private var debounceWorkItem: DispatchWorkItem?
    private init() {}

    func updateScrollOffset(_ offset: CGFloat) {
        if !hasInitialOffset {
            lastOffset = offset
            hasInitialOffset = true
            return
        }

        let delta = offset - lastOffset
        lastOffset = offset

        guard abs(delta) < 100 else {
            accumulatedDelta = 0
            return
        }

        guard abs(delta) > 0.5 else { return }

        if (accumulatedDelta > 0 && delta < 0) || (accumulatedDelta < 0 && delta > 0) {
            accumulatedDelta = delta
        } else {
            accumulatedDelta += delta
        }

        if offset > -20 {
            accumulatedDelta = 0
            setVisible(true)
            return
        }

        if accumulatedDelta < -80 {
            setVisible(false)
            accumulatedDelta = 0
        } else if accumulatedDelta > 30 {
            setVisible(true)
            accumulatedDelta = 0
        }
    }

    func resetForTabSwitch() {
        lastOffset = 0
        hasInitialOffset = false
        accumulatedDelta = 0
        debounceWorkItem?.cancel()
        show()
    }

    func show() { setVisible(true) }

    private func setVisible(_ visible: Bool) {
        guard isVisible != visible else { return }
        debounceWorkItem?.cancel()
        if visible {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { self.isVisible = true }
        } else {
            let work = DispatchWorkItem { [weak self] in
                guard let self = self, self.isVisible != false else { return }
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { self.isVisible = false }
            }
            debounceWorkItem = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08, execute: work)
        }
    }
}

// MARK: - Scroll To Top Floating Button

struct ScrollToTopFloatingButton: View {
    @Environment(\.appTheme) private var theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button {
            ScrollToTopNotifier.shared.scrollToTop()
        } label: {
            Image(systemName: "arrow.up")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(colorScheme == .dark ? .white : .black)
                .frame(width: 52, height: 52)
                .wallezFloatingGlass(cornerRadius: 26)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }
}

class ScrollToTopNotifier: ObservableObject {
    static let shared = ScrollToTopNotifier()
    @Published var trigger = false
    private init() {}

    func scrollToTop() {
        trigger.toggle()
    }
}

// MARK: - Tab Content Wrappers

struct HomeScreenContent: View {
    var onSearch: () -> Void = {}
    var onSettings: () -> Void = {}
    var onPremium: () -> Void = {}
    var onDrawer: () -> Void = {}
    var onRecentlyViewed: () -> Void = {}
    var onSwitchTab: (Int) -> Void = { _ in }

    var body: some View {
        HomeScreen(
            onSearch: onSearch,
            onSettings: onSettings,
            onPremium: onPremium,
            onDrawer: onDrawer,
            onRecentlyViewed: onRecentlyViewed,
            onSwitchTab: onSwitchTab
        )
        .environmentObject(HomeScreenState.shared)
    }
}

struct CategoriesScreenContent: View {
    var onSearch: () -> Void = {}
    var onSettings: () -> Void = {}
    var onPremium: () -> Void = {}
    var onDrawer: () -> Void = {}
    var onRecentlyViewed: () -> Void = {}

    var body: some View {
        CategoriesScreen(
            onSearch: onSearch,
            onSettings: onSettings,
            onPremium: onPremium,
            onDrawer: onDrawer,
            onRecentlyViewed: onRecentlyViewed
        )
    }
}

struct FavoritesScreenContent: View {
    var onSearch: () -> Void = {}
    var onSettings: () -> Void = {}
    var onPremium: () -> Void = {}
    var onDrawer: () -> Void = {}
    var onRecentlyViewed: () -> Void = {}

    var body: some View {
        FavoritesScreen(
            onSearch: onSearch,
            onSettings: onSettings,
            onPremium: onPremium,
            onDrawer: onDrawer,
            onRecentlyViewed: onRecentlyViewed
        )
    }
}

// MARK: - Shared State

class HomeScreenState: ObservableObject {
    static let shared = HomeScreenState()
    @Published var showSortSheet = false
    private init() {}
}

class BannerDragState: ObservableObject {
    static let shared = BannerDragState()
    @Published var isDragging = false
    private init() {}
}

class TrendingScreenState: ObservableObject {
    static let shared = TrendingScreenState()
    @Published var showSortSheet = false
    private init() {}
}
