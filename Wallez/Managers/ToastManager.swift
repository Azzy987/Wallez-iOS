import SwiftUI

// MARK: - Toast Manager
@MainActor
class ToastManager: ObservableObject {
    static let shared = ToastManager()

    @Published var showToast = false
    @Published var toastMessage = ""
    @Published var toastType: ToastView.ToastType = .info
    /// Optional trailing action (e.g. "Open"). When nil, no action button shows.
    @Published var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    private var dismissWork: DispatchWorkItem?

    private init() {}

    // MARK: Presentation

    private func present(
        message: String,
        type: ToastView.ToastType,
        duration: TimeInterval = 2,
        actionLabel: String? = nil,
        action: (() -> Void)? = nil
    ) {
        toastMessage = message
        toastType = type
        self.actionLabel = actionLabel
        self.action = action
        withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
            showToast = true
        }
        scheduleDismiss(after: duration)
    }

    /// Auto-dismiss driven here (not in the view) so repeated toasts reschedule
    /// correctly instead of relying on a one-shot `onAppear` timer.
    private func scheduleDismiss(after seconds: TimeInterval) {
        dismissWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                self?.showToast = false
            }
        }
        dismissWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    // MARK: Public toasts

    func showFavoriteToast(wallpaperName: String, isAdded: Bool) {
        let action = isAdded ? "added to" : "removed from"
        present(message: "\(wallpaperName) \(action) favorites",
                type: isAdded ? .favorite : .unfavorite,
                duration: 2)
    }

    func showDownloadToast(message: String) {
        present(message: message, type: .download, duration: 2)
    }

    /// Success toast with an action button (defaults to "Open" → Photos).
    func showSuccessToast(message: String, actionLabel: String? = "Open", action: (() -> Void)? = nil) {
        present(message: message,
                type: .download,
                duration: 4,
                actionLabel: actionLabel,
                action: action ?? { ToastManager.openPhotosApp() })
    }

    func showShareToast(message: String) {
        present(message: message, type: .share, duration: 2)
    }

    func showInfoToast(message: String) {
        present(message: message, type: .info, duration: 2)
    }

    func showErrorToast(message: String) {
        present(message: message, type: .error, duration: 3)
    }

    func hideToast() {
        dismissWork?.cancel()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            showToast = false
        }
    }

    // MARK: Helpers

    static func openPhotosApp() {
        guard let url = URL(string: "photos-redirect://") else { return }
        UIApplication.shared.open(url, options: [:])
    }
}
