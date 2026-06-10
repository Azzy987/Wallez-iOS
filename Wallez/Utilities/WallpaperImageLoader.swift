import UIKit

enum WallpaperImageLoader {
    /// Loads a full wallpaper image using in-memory + URL cache before networking.
    static func load(from urlString: String) async -> UIImage? {
        guard let url = URL(string: urlString) else { return nil }

        if let cached = ImageCache.shared.getUIImage(for: url) {
            return cached
        }

        let request = URLRequest(url: url)
        if let response = URLCache.shared.cachedResponse(for: request),
           let image = await decode(response.data) {
            ImageCache.shared.setUIImage(image, for: url)
            return image
        }

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let image = await decode(data) else {
            return nil
        }

        if let response = response as? HTTPURLResponse, (200...299).contains(response.statusCode) {
            URLCache.shared.storeCachedResponse(
                CachedURLResponse(response: response, data: data),
                for: request
            )
        }
        ImageCache.shared.setUIImage(image, for: url)
        return image
    }

    private static func decode(_ data: Data) async -> UIImage? {
        await Task.detached(priority: .userInitiated) {
            UIImage(data: data)
        }.value
    }
}
