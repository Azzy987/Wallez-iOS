import SwiftUI

struct CachedAsyncImage<Content>: View where Content: View {
    private let url: URL?
    private let content: (AsyncImagePhase) -> Content
    @State private var phase: AsyncImagePhase = .empty
    
    init(
        url: URL?,
        scale: CGFloat = 1.0,
        transaction: Transaction = Transaction(),
        @ViewBuilder content: @escaping (AsyncImagePhase) -> Content
    ) {
        self.url = url
        self.content = content
    }
    
    var body: some View {
        content(phase)
            .task(id: url?.absoluteString) {
                await load()
            }
    }

    @MainActor
    private func load() async {
        guard let url else {
            phase = .failure(URLError(.badURL))
            return
        }

        if let cached = ImageCache.shared[url] {
            phase = .success(cached)
            return
        }

        if let cachedUIImage = ImageCache.shared.getUIImage(for: url) {
            let image = Image(uiImage: cachedUIImage)
            ImageCache.shared[url] = image
            phase = .success(image)
            return
        }

        phase = .empty
        guard let uiImage = await WallpaperImageLoader.load(from: url.absoluteString) else {
            phase = .failure(URLError(.cannotLoadFromNetwork))
            return
        }

        let image = Image(uiImage: uiImage)
        ImageCache.shared[url] = image
        phase = .success(image)
    }
}

// Improved ImageCache with memory management
class ImageCache {
    static let shared = ImageCache()

    private var cache: NSCache<NSURL, AnyObject> = NSCache()
    // Secondary cache for UIImage — used by WallpaperDetailScreen.loadCachedImage()
    private var uiImageCache: NSCache<NSURL, UIImage> = NSCache()
    // 50MB memory limit (precious for wallpaper app); 200MB disk via URLCache
    private let maxMemoryUsage: Int = 50 * 1024 * 1024  // 50MB
    private let maxItemCount: Int = 150

    private init() {
        cache.totalCostLimit = maxMemoryUsage
        cache.countLimit = maxItemCount
        uiImageCache.totalCostLimit = maxMemoryUsage
        uiImageCache.countLimit = maxItemCount

        // Configure URLCache for 200MB disk, 50MB memory
        URLCache.shared = URLCache(
            memoryCapacity: 50 * 1024 * 1024,   // 50MB
            diskCapacity: 200 * 1024 * 1024,     // 200MB
            diskPath: "wallpaper_image_cache"
        )

        // Clear cache when receiving memory warning
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(clearCache),
            name: UIApplication.didReceiveMemoryWarningNotification,
            object: nil
        )
    }

    subscript(url: URL?) -> Image? {
        get {
            guard let url = url else { return nil }
            return cache.object(forKey: url as NSURL) as? Image
        }
        set {
            guard let url = url else { return }
            if let image = newValue {
                // Estimate memory cost based on image size
                let cost = estimateImageMemoryCost(image)
                cache.setObject(image as AnyObject, forKey: url as NSURL, cost: cost)
            } else {
                cache.removeObject(forKey: url as NSURL)
            }
        }
    }

    // UIImage access for non-SwiftUI code paths
    func getUIImage(for url: URL?) -> UIImage? {
        guard let url = url else { return nil }
        return uiImageCache.object(forKey: url as NSURL)
    }

    func setUIImage(_ image: UIImage, for url: URL?) {
        guard let url = url else { return }
        uiImageCache.setObject(image, forKey: url as NSURL)
    }
    
    @objc private func clearCache() {
        cache.removeAllObjects()
        uiImageCache.removeAllObjects()
    }
    
    private func estimateImageMemoryCost(_ image: Image) -> Int {
        // Better estimation based on typical category thumbnail sizes
        // Category thumbnails are usually smaller, estimate ~100KB
        return 100 * 1024
    }
    
    func removeAll() {
        cache.removeAllObjects()
        uiImageCache.removeAllObjects()
    }
    
    func remove(url: URL) {
        cache.removeObject(forKey: url as NSURL)
        uiImageCache.removeObject(forKey: url as NSURL)
    }
}
