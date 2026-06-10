import UIKit

/// Samples wallpaper brightness behind preview chrome (clock, widgets) for adaptive foreground color.
enum WallpaperLuminance {
    /// `true` → use white/light foreground; `false` → use dark foreground on light wallpapers.
    static func prefersLightForeground(
        in image: UIImage,
        normalizedRect: CGRect = CGRect(x: 0.12, y: 0.14, width: 0.76, height: 0.22)
    ) -> Bool {
        guard let average = averageLuminance(in: image, normalizedRect: normalizedRect) else {
            return true
        }
        return average < 0.58
    }

    private static func averageLuminance(in image: UIImage, normalizedRect: CGRect) -> CGFloat? {
        let sampleWidth = 48
        let sampleHeight = 48

        let imageSize = image.size
        guard imageSize.width > 0, imageSize.height > 0 else { return nil }

        let crop = CGRect(
            x: normalizedRect.origin.x * imageSize.width,
            y: normalizedRect.origin.y * imageSize.height,
            width: normalizedRect.width * imageSize.width,
            height: normalizedRect.height * imageSize.height
        ).integral

        guard let cgImage = image.cgImage,
              let cropped = cgImage.cropping(to: crop) else { return nil }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var bitmap = [UInt8](repeating: 0, count: sampleWidth * sampleHeight * 4)
        guard let context = CGContext(
            data: &bitmap,
            width: sampleWidth,
            height: sampleHeight,
            bitsPerComponent: 8,
            bytesPerRow: sampleWidth * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        context.draw(cropped, in: CGRect(x: 0, y: 0, width: sampleWidth, height: sampleHeight))

        var total: CGFloat = 0
        let pixelCount = sampleWidth * sampleHeight
        for index in stride(from: 0, to: bitmap.count, by: 4) {
            let r = CGFloat(bitmap[index]) / 255
            let g = CGFloat(bitmap[index + 1]) / 255
            let b = CGFloat(bitmap[index + 2]) / 255
            total += 0.2126 * r + 0.7152 * g + 0.0722 * b
        }
        return total / CGFloat(pixelCount)
    }
}
