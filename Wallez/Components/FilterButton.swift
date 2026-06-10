// FilterButton.swift
import SwiftUI
import CoreImage
import CoreImage.CIFilterBuiltins

struct FilterButton: View {
    let filter: WallpaperFilter
    let isSelected: Bool
    let image: UIImage
    let wallpaperId: String
    let action: () -> Void
    let onLockedTap: () -> Void

    @Environment(\.appTheme) private var theme
    @EnvironmentObject private var filterLockManager: FilterLockManager

    @State private var filteredPreview: UIImage?
    @State private var isLoading = true

    private let thumbWidth: CGFloat = 68
    private let thumbHeight: CGFloat = 88

    var body: some View {
        let isUnlocked = filterLockManager.isFilterUnlocked(filter, for: wallpaperId)

        Button(action: {
            if isUnlocked {
                action()
            } else {
                onLockedTap()
            }
        }) {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    Group {
                        if isLoading {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(theme.surfaceVariant.opacity(0.5))
                                .frame(width: thumbWidth, height: thumbHeight)
                                .overlay(
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: WallezBrand.accentStops[1]))
                                )
                        } else {
                            (filteredPreview != nil ? Image(uiImage: filteredPreview!) : Image(uiImage: image))
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: thumbWidth, height: thumbHeight)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                                            .strokeBorder(WallezBrand.accentGradient, lineWidth: 2.5)
                                    }
                                }
                                .opacity(isUnlocked ? 1.0 : 0.55)
                        }
                    }

                    if isSelected && !isLoading {
                        ZStack {
                            Circle()
                                .fill(WallezBrand.accentGradient)
                                .frame(width: 22, height: 22)
                            Image(systemName: "checkmark")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(WallezBrand.onAccent)
                        }
                        .offset(x: 6, y: -6)
                        .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                    }

                    if !isUnlocked && !isLoading {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Color.black.opacity(0.35))
                            .frame(width: thumbWidth, height: thumbHeight)
                            .overlay(
                                Image(systemName: "lock.fill")
                                    .font(.body.weight(.semibold))
                                    .foregroundColor(.white)
                            )
                    }
                }

                Text(filter.displayName)
                    .font(.caption2.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(isUnlocked ? Color.white.opacity(0.92) : Color.white.opacity(0.48))
                    .lineLimit(1)
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
            }
        }
        .buttonStyle(.plain)
        .task(id: "\(filter.rawValue)-\(wallpaperId)") {
            let isUnlocked = filterLockManager.isFilterUnlocked(filter, for: wallpaperId)

            if filter == .noFilter {
                filteredPreview = image
                isLoading = false
            } else if isUnlocked {
                await generateFilterPreviewAsync()
            } else {
                filteredPreview = image
                isLoading = false
            }
        }
    }

    private func generateFilterPreviewAsync() async {
        isLoading = true

        let cacheKey = "\(filter.rawValue)_preview_\(image.hashValue)"
        if let cachedImage = ImageFilterCache.shared.image(for: cacheKey) {
            filteredPreview = cachedImage
            isLoading = false
            return
        }

        let filter = filter
        let sourceImage = image
        let size = CGSize(width: thumbWidth, height: thumbHeight)
        let preview = await Task.detached(priority: .utility) {
            let context = CIContext(options: [
                .useSoftwareRenderer: false,
                .workingColorSpace: CGColorSpaceCreateDeviceRGB()
            ])

            let resizedImage = sourceImage.resized(to: size)

            guard let ciImage = CIImage(image: resizedImage) else {
                return resizedImage
            }

            if let outputImage = filter.apply(to: ciImage, context: context) {
                ImageFilterCache.shared.setImage(outputImage, for: cacheKey)
                return outputImage
            }
            return resizedImage
        }.value

        guard !Task.isCancelled else { return }
        filteredPreview = preview
        isLoading = false
    }
}

// MARK: - UIImage Extension
extension UIImage {
    func resized(to size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1

        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            self.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

// MARK: - WallpaperFilter Extension
extension WallpaperFilter {
    func apply(to image: CIImage, context: CIContext) -> UIImage? {
        var outputImage: CIImage?

        switch self {
        case .noFilter:
            return UIImage(ciImage: image)

        case .addictiveBlue:
            outputImage = applyColorFilter(to: image, r: 0.8, g: 1.0, b: 1.2)

        case .addictiveRed:
            outputImage = applyColorFilter(to: image, r: 1.2, g: 0.8, b: 0.8)

        case .aden:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.1, saturation: 1.1)

        case .brooklyn:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.1, saturation: 1.2)

        case .earlybird:
            outputImage = applyFilter(to: image, brightness: 0.9, contrast: 1.2, saturation: 0.8)

        case .gingham:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 0.9, saturation: 0.9)

        case .hudson:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.2, saturation: 0.8)

        case .inkwell:
            outputImage = applyGrayscaleFilter(to: image)

        case .lark:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.0, saturation: 1.1)

        case .lofi:
            outputImage = applyFilter(to: image, brightness: 1.2, contrast: 0.9, saturation: 0.9)

        case .maven:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.1, saturation: 1.2)

        case .mayfair:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.0, saturation: 1.1)

        case .moon:
            outputImage = applyGrayscaleFilter(to: image, intensity: 1.1)

        case .perpetua:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.1, saturation: 1.0)

        case .reyes:
            outputImage = applyFilter(to: image, brightness: 1.2, contrast: 1.0, saturation: 0.9)

        case .rise:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.0, saturation: 1.1)

        case .slumber:
            outputImage = applyFilter(to: image, brightness: 0.9, contrast: 1.0, saturation: 1.2)

        case .stinson:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.1, saturation: 1.0)

        case .toaster:
            outputImage = applyFilter(to: image, brightness: 1.3, contrast: 0.9, saturation: 0.8)

        case .valencia:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.0, saturation: 1.1)

        case .walden:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.2, saturation: 1.1)

        case .willow:
            outputImage = applyGrayscaleFilter(to: image, intensity: 0.9)

        case .xpro2:
            outputImage = applyFilter(to: image, brightness: 1.2, contrast: 0.9, saturation: 0.8)

        case .crema:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.0, saturation: 0.9)

        case .ludwig:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.1, saturation: 1.1)

        case .sierra:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.0, saturation: 1.0)

        case .skyline:
            outputImage = applyFilter(to: image, brightness: 1.0, contrast: 1.1, saturation: 1.2)

        case .dogpatch:
            outputImage = applyFilter(to: image, brightness: 1.2, contrast: 1.0, saturation: 0.9)

        case .vesper:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 0.9, saturation: 1.1)

        case .amaro:
            outputImage = applyFilter(to: image, brightness: 1.1, contrast: 1.2, saturation: 1.1)
        }

        guard let output = outputImage,
              let cgImage = context.createCGImage(output, from: output.extent) else {
            return nil
        }

        return UIImage(cgImage: cgImage)
    }

    private func applyColorFilter(to image: CIImage, r: CGFloat, g: CGFloat, b: CGFloat) -> CIImage? {
        let filter = CIFilter.colorMatrix()
        filter.setValue(image, forKey: kCIInputImageKey)
        filter.setValue(CIVector(x: r, y: 0, z: 0, w: 0), forKey: "inputRVector")
        filter.setValue(CIVector(x: 0, y: g, z: 0, w: 0), forKey: "inputGVector")
        filter.setValue(CIVector(x: 0, y: 0, z: b, w: 0), forKey: "inputBVector")
        filter.setValue(CIVector(x: 0, y: 0, z: 0, w: 1), forKey: "inputAVector")
        return filter.outputImage
    }

    private func applyFilter(to image: CIImage, brightness: CGFloat, contrast: CGFloat, saturation: CGFloat) -> CIImage? {
        let brightnessFilter = CIFilter.colorControls()
        brightnessFilter.setValue(image, forKey: kCIInputImageKey)
        brightnessFilter.setValue(brightness - 1, forKey: kCIInputBrightnessKey)
        brightnessFilter.setValue(contrast, forKey: kCIInputContrastKey)
        brightnessFilter.setValue(saturation, forKey: kCIInputSaturationKey)
        return brightnessFilter.outputImage
    }

    private func applyGrayscaleFilter(to image: CIImage, intensity: CGFloat = 1.0) -> CIImage? {
        let filter = CIFilter.colorMonochrome()
        filter.setValue(image, forKey: kCIInputImageKey)
        filter.setValue(CIColor(red: 0.7, green: 0.7, blue: 0.7), forKey: kCIInputColorKey)
        filter.setValue(intensity, forKey: kCIInputIntensityKey)
        return filter.outputImage
    }
}
