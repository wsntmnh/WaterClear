import UIKit
import CoreGraphics

enum EraseMode: String, CaseIterable, Identifiable {
    case heal
    case blur
    case mosaic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .heal: return "智能修复"
        case .blur: return "模糊"
        case .mosaic: return "马赛克"
        }
    }

    var hint: String {
        switch self {
        case .heal: return "用四周像素往里补，纯色、渐变背景最干净"
        case .blur: return "把水印糊掉，背景花纹复杂时更自然"
        case .mosaic: return "打格子盖住，最稳但看得出格子"
        }
    }
}

/// 蒙版的像素包围盒，所有像素运算只在这个范围内跑
struct MaskBounds {
    let x0: Int
    let y0: Int
    let x1: Int
    let y1: Int

    var width: Int { x1 - x0 + 1 }
    var height: Int { y1 - y0 + 1 }
}

/// 一张可逐像素处理的 RGBA 位图
final class PixelBuffer {
    let width: Int
    let height: Int
    var data: [UInt8]

    init?(image: UIImage) {
        guard let cg = image.cgImage else { return nil }
        let w = cg.width
        let h = cg.height
        guard w > 1, h > 1 else { return nil }

        var buffer = [UInt8](repeating: 0, count: w * h * 4)
        let ok = buffer.withUnsafeMutableBytes { raw -> Bool in
            guard let base = raw.baseAddress,
                  let ctx = CGContext(data: base,
                                      width: w,
                                      height: h,
                                      bitsPerComponent: 8,
                                      bytesPerRow: w * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            // 同尺寸 1:1 拷贝，关掉插值可以省一轮重采样
            ctx.interpolationQuality = .none
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard ok else { return nil }
        width = w
        height = h
        data = buffer
    }

    func makeImage() -> UIImage? {
        let made = data.withUnsafeMutableBytes { raw -> CGImage? in
            guard let base = raw.baseAddress,
                  let ctx = CGContext(data: base,
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            // makeImage 会拷贝像素，这里不用再复制一份数组
            return ctx.makeImage()
        }
        guard let image = made else { return nil }
        return UIImage(cgImage: image)
    }

    // MARK: - 边缘逐层修复

    /// 从蒙版边界往里，逐层用已知邻域的加权平均填色，只在 bounds 内运算
    func heal(mask: [UInt8], bounds: MaskBounds) {
        let w = width
        let h = height
        let x0 = bounds.x0
        let y0 = bounds.y0
        let x1 = bounds.x1
        let y1 = bounds.y1

        guard x1 > x0, y1 > y0 else { return }

        // 1 = 已知，0 = 待填
        var known = [UInt8](repeating: 1, count: w * h)
        for y in y0...y1 {
            let row = y * w
            for x in x0...x1 where mask[row + x] > 40 {
                known[row + x] = 0
            }
        }

        var queued = [UInt8](repeating: 0, count: w * h)
        var queue = [Int32]()
        queue.reserveCapacity(bounds.width * bounds.height)

        @inline(__always)
        func enqueue(_ idx: Int) {
            if queued[idx] == 0 && known[idx] == 0 {
                queued[idx] = 1
                queue.append(Int32(idx))
            }
        }

        // 边界层：紧挨已知像素的那一圈
        for y in y0...y1 {
            let row = y * w
            for x in x0...x1 {
                let idx = row + x
                guard known[idx] == 0 else { continue }
                var edge = false
                if x > 0, known[idx - 1] == 1 { edge = true }
                if !edge, x < w - 1, known[idx + 1] == 1 { edge = true }
                if !edge, y > 0, known[idx - w] == 1 { edge = true }
                if !edge, y < h - 1, known[idx + w] == 1 { edge = true }
                if !edge, x > 0, y > 0, known[idx - w - 1] == 1 { edge = true }
                if !edge, x < w - 1, y > 0, known[idx - w + 1] == 1 { edge = true }
                if !edge, x > 0, y < h - 1, known[idx + w - 1] == 1 { edge = true }
                if !edge, x < w - 1, y < h - 1, known[idx + w + 1] == 1 { edge = true }
                if edge { enqueue(idx) }
            }
        }

        var cursor = 0
        while cursor < queue.count {
            let idx = Int(queue[cursor])
            cursor += 1
            if known[idx] == 1 { continue }

            let x = idx % w
            let y = idx / w

            var r = 0.0
            var g = 0.0
            var b = 0.0
            var a = 0.0
            var weight = 0.0

            for dy in -1...1 {
                let ny = y + dy
                if ny < 0 || ny >= h { continue }
                for dx in -1...1 {
                    if dx == 0 && dy == 0 { continue }
                    let nx = x + dx
                    if nx < 0 || nx >= w { continue }
                    let n = ny * w + nx
                    guard known[n] == 1 else { continue }
                    let wgt = 1.0 / Double(dx * dx + dy * dy)
                    let p = n * 4
                    r += Double(data[p]) * wgt
                    g += Double(data[p + 1]) * wgt
                    b += Double(data[p + 2]) * wgt
                    a += Double(data[p + 3]) * wgt
                    weight += wgt
                }
            }

            if weight > 0 {
                let p = idx * 4
                data[p] = UInt8(clamping: Int(r / weight))
                data[p + 1] = UInt8(clamping: Int(g / weight))
                data[p + 2] = UInt8(clamping: Int(b / weight))
                data[p + 3] = UInt8(clamping: Int(a / weight))
            }
            known[idx] = 1

            for dy in -1...1 {
                let ny = y + dy
                if ny < 0 || ny >= h { continue }
                for dx in -1...1 {
                    if dx == 0 && dy == 0 { continue }
                    let nx = x + dx
                    if nx < 0 || nx >= w { continue }
                    let n = ny * w + nx
                    if known[n] == 0 { enqueue(n) }
                }
            }
        }
    }

    // MARK: - 模糊

    func blur(mask: [UInt8], bounds: MaskBounds, radius: Int) {
        let w = width
        let h = height
        let r = max(2, radius)
        let step = max(1, r / 3)
        let source = data
        var output = data

        for y in bounds.y0...bounds.y1 {
            for x in bounds.x0...bounds.x1 {
                let idx = y * w + x
                guard mask[idx] > 40 else { continue }

                var r0 = 0.0
                var g0 = 0.0
                var b0 = 0.0
                var count = 0.0
                var dy = -r
                while dy <= r {
                    let ny = min(h - 1, max(0, y + dy))
                    var dx = -r
                    while dx <= r {
                        let nx = min(w - 1, max(0, x + dx))
                        let p = (ny * w + nx) * 4
                        r0 += Double(source[p])
                        g0 += Double(source[p + 1])
                        b0 += Double(source[p + 2])
                        count += 1
                        dx += step
                    }
                    dy += step
                }
                guard count > 0 else { continue }
                let p = idx * 4
                output[p] = UInt8(clamping: Int(r0 / count))
                output[p + 1] = UInt8(clamping: Int(g0 / count))
                output[p + 2] = UInt8(clamping: Int(b0 / count))
            }
        }
        data = output
    }

    // MARK: - 马赛克

    func mosaic(mask: [UInt8], bounds: MaskBounds, block: Int) {
        let w = width
        let h = height
        let size = max(4, block)
        let source = data
        var output = data

        // 块对齐到全局网格，避免边缘出现半格
        var by = (bounds.y0 / size) * size
        while by <= bounds.y1 {
            var bx = (bounds.x0 / size) * size
            while bx <= bounds.x1 {
                let x1 = min(w, bx + size)
                let y1 = min(h, by + size)
                var r = 0.0
                var g = 0.0
                var b = 0.0
                var count = 0.0
                for y in by..<y1 {
                    let row = y * w
                    for x in bx..<x1 {
                        let p = (row + x) * 4
                        r += Double(source[p])
                        g += Double(source[p + 1])
                        b += Double(source[p + 2])
                        count += 1
                    }
                }
                if count > 0 {
                    let ar = UInt8(clamping: Int(r / count))
                    let ag = UInt8(clamping: Int(g / count))
                    let ab = UInt8(clamping: Int(b / count))
                    for y in by..<y1 {
                        let row = y * w
                        for x in bx..<x1 {
                            let idx = row + x
                            guard mask[idx] > 40 else { continue }
                            let p = idx * 4
                            output[p] = ar
                            output[p + 1] = ag
                            output[p + 2] = ab
                        }
                    }
                }
                bx += size
            }
            by += size
        }
        data = output
    }
}

enum WaterClear {
    static func process(image: UIImage, mask: UIImage, mode: EraseMode) -> UIImage? {
        guard let buffer = PixelBuffer(image: image),
              let maskBytes = grayBytes(from: mask, width: buffer.width, height: buffer.height),
              let bounds = maskBounds(maskBytes, width: buffer.width, height: buffer.height) else { return nil }

        switch mode {
        case .heal:
            buffer.heal(mask: maskBytes, bounds: bounds)
        case .blur:
            buffer.blur(mask: maskBytes, bounds: bounds, radius: 14)
        case .mosaic:
            buffer.mosaic(mask: maskBytes, bounds: bounds, block: 16)
        }
        return buffer.makeImage()
    }

    /// 一次扫描得到蒙版包围盒（外扩 1px，供邻域计算）
    static func maskBounds(_ mask: [UInt8], width: Int, height: Int) -> MaskBounds? {
        var minX = width
        var minY = height
        var maxX = -1
        var maxY = -1
        for y in 0..<height {
            let row = y * width
            for x in 0..<width where mask[row + x] > 40 {
                if x < minX { minX = x }
                if x > maxX { maxX = x }
                if y < minY { minY = y }
                if y > maxY { maxY = y }
            }
        }
        guard maxX >= 0 else { return nil }
        return MaskBounds(x0: max(0, minX - 1),
                          y0: max(0, minY - 1),
                          x1: min(width - 1, maxX + 1),
                          y1: min(height - 1, maxY + 1))
    }

    private static func grayBytes(from image: UIImage, width: Int, height: Int) -> [UInt8]? {
        guard let cg = image.cgImage else { return nil }
        var bytes = [UInt8](repeating: 0, count: width * height)
        let ok = bytes.withUnsafeMutableBytes { raw -> Bool in
            guard let base = raw.baseAddress,
                  let ctx = CGContext(data: base,
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: width,
                                      space: CGColorSpaceCreateDeviceGray(),
                                      bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.interpolationQuality = .none
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return ok ? bytes : nil
    }
}
