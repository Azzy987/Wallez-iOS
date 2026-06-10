import Foundation

/// Builds CloudFront image-transform URLs for downloads.
///
/// CloudFront (Thumbor-style) resizes on the fly via a `/fit-in/WxH/` segment
/// inserted right after the host. `fit-in` preserves aspect ratio and bounds the
/// image inside the box, so a 9:16 source (e.g. 1440×2560) requested at
/// `/fit-in/1080x1920/` comes back as exactly 1080×1920.
enum WallpaperImageURL {

    /// Standard "Full HD" download size (portrait phone wallpaper).
    static let standardSize = (width: 1080, height: 1920)

    /// A `fit-in/WxH` transformed URL. Any existing `fit-in` segment (e.g. on a
    /// thumbnail URL) is stripped first so we never double-transform.
    static func resized(_ urlString: String, width: Int, height: Int) -> String {
        guard let (host, path) = cleaned(urlString) else { return urlString }
        return "https://\(host)/fit-in/\(width)x\(height)\(path)"
    }

    /// Convenience for the standard Full HD size.
    static func standardHD(_ urlString: String) -> String {
        resized(urlString, width: standardSize.width, height: standardSize.height)
    }

    /// The original, full-resolution URL (any `fit-in` segment removed).
    static func original(_ urlString: String) -> String {
        guard let (host, path) = cleaned(urlString) else { return urlString }
        return "https://\(host)\(path)"
    }

    /// Splits a CloudFront URL into (host, path) with any leading
    /// `/fit-in/WxH` transform segment removed from the path.
    private static func cleaned(_ urlString: String) -> (host: String, path: String)? {
        guard let url = URL(string: urlString), let host = url.host else { return nil }
        var path = url.path
        if let range = path.range(of: "^/fit-in/\\d+x\\d+", options: .regularExpression) {
            path.removeSubrange(range)
        }
        if !path.hasPrefix("/") { path = "/" + path }
        return (host, path)
    }
}
