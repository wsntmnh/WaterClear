import UIKit
import ImageIO

enum ImageLoader {
    /// 工作图最长边。再大对水印区域没有额外收益，只增加解码和运算时间
    static let maxDimension: CGFloat = 2400

    /// 用 ImageIO 按目标尺寸直接解码：不把整张原图读进内存，HEIC 也能读
    static func thumbnail(from data: Data, maxDimension: CGFloat = maxDimension) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData,
                                                       [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxDimension)
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }

    /// 已经是 UIImage 时的兜底：摆正方向并按最长边缩放
    static func normalized(_ image: UIImage, maxDimension: CGFloat = maxDimension) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(width: max(1, (image.size.width * scale).rounded()),
                            height: max(1, (image.size.height * scale).rounded()))
        guard scale < 1 || image.imageOrientation != .up else { return image }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
