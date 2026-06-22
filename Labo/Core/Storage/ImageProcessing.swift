import Foundation
import ImageIO
import UIKit

struct PreparedImageData {
    var fullSizeData: Data
    var thumbnailData: Data
}

enum ImageProcessing {
    static func prepareJPEGData(
        _ data: Data,
        maxPixelSize: CGFloat = 1600,
        thumbnailPixelSize: CGFloat = 420,
        compressionQuality: CGFloat = 0.82
    ) -> PreparedImageData? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let fullImage = downsample(source: source, maxPixelSize: maxPixelSize),
              let thumbnailImage = downsample(source: source, maxPixelSize: thumbnailPixelSize),
              let fullData = jpegData(from: fullImage, compressionQuality: compressionQuality),
              let thumbnailData = jpegData(from: thumbnailImage, compressionQuality: 0.76) else {
            return nil
        }

        return PreparedImageData(fullSizeData: fullData, thumbnailData: thumbnailData)
    }

    static func image(from data: Data) -> UIImage? {
        UIImage(data: data)
    }

    private static func downsample(source: CGImageSource, maxPixelSize: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: false,
            kCGImageSourceThumbnailMaxPixelSize: max(1, Int(maxPixelSize))
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return UIImage(cgImage: cgImage)
    }

    private static func jpegData(from image: UIImage, compressionQuality: CGFloat) -> Data? {
        image.jpegData(compressionQuality: compressionQuality)
    }
}
