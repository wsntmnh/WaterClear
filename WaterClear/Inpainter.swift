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
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard ok else { return nil }
        width = w
        height = h
        data = buffer
    }

    func makeImage() -> UIImage? {
        var copy = data
        let made = copy.withUnsafeMutableBytes { raw -> CGImage? in
            guard let base = raw.baseAddress,
                  let ctx = CGContext(data: base,
                                      width: width,
                                      height: height,
                                      bitsPerComponent: 8,
                                      bytesPerRow: width * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            return ctx.makeImage()
        }
        guard let image = made else { return nil }
        return UIImage(cgImage: image)
    }

    // MARK: - 分层修复

    /// 从蒙版边界往里，逐层用已知邻域的加权平均填色
    func heal(mask: [UInt8]) {
        let w = width
        let h = height
        var known = [Bool](repeating: true, count: w * h)
        var masked: [Int] = []
        masked.reserveCapacity(w * h / 20)
        for i in 0..<(w * h) where mask[i] > 40 {
            known[i] = false
            masked.append(i)
        }
        guard !masked.isEmpty else { return }

        var queued = [Bool](repeating: false, count: w * h)
        var queue: [Int] = []
        queue.reserveCapacity(masked.count)

        func tryEnqueue(_ idx: Int) {
            guard !queued[idx], !known[idx] else { return }
            queued[idx] = true
            queue.append(idx)
        }

        for idx in masked {
            let x = idx % w
            let y = idx / w
            var hasKnown = false
            for dy in -1...1 {
                for dx in -1...1 where !(dx == 0 && dy == 0) {
                    let nx = x + dx
                    let ny = y + dy
                    if nx < 0 || nx >= w || ny < 0 || ny >= h { continue }
                    if known[ny * w + nx] {
                        hasKnown = true
                        break
                    }
                }
                if hasKnown { break }
            }
            if hasKnown { tryEnqueue(idx) }
        }

        var cursor = 0
        while cursor < queue.count {
            let idx = queue[cursor]
            cursor += 1
            guard !known[idx] else { continue }
            let x = idx % w
            let y = idx / w

            var r = 0.0
            var g = 0.0
            var b = 0.0
            var a = 0.0
            var weight = 0.0

            for dy in -1...1 {
                for dx in -1...1 where !(dx == 0 && dy == 0) {
                    let nx = x + dx
                    let ny = y + dy
                    if nx < 0 || nx >= w || ny < 0 || ny >= h { continue }
                    let n = ny * w + nx
                    guard known[n] else { continue }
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
            known[idx] = true

            for dy in -1...1 {
                for dx in -1...1 where !(dx == 0 && dy == 0) {
                    let nx = x + dx
                    let ny = y + dy
                    if nx < 0 || nx >= w || ny < 0 || ny >= h { continue }
                    let n = ny * w + nx
                    if !known[n] { tryEnqueue(n) }
                }
            }
        }
    }

    // MARK: - 模糊

    func blur(mask: [UInt8], radius: Int) {
        let w = width
        let h = height
        let r = max(2, radius)
        let step = max(1, r / 3)
        var output = data

        for idx in 0..<(w * h) where mask[idx] > 40 {
            let x = idx % w
            let y = idx / w
            var r0 = 0.0
            var g0 = 0.0
            var b0 = 0.0
            var count = 0.0
            for dy in stride(from: -r, through: r, by: step) {
                for dx in stride(from: -r, through: r, by: step) {
                    let nx = min(w - 1, max(0, x + dx))
                    let ny = min(h - 1, max(0, y + dy))
                    let p = (ny * w + nx) * 4
                    r0 += Double(data[p])
                    g0 += Double(data[p + 1])
                    b0 += Double(data[p + 2])
                    count += 1
                }
            }
            guard count > 0 else { continue }
            let p = idx * 4
            output[p] = UInt8(clamping: Int(r0 / count))
            output[p + 1] = UInt8(clamping: Int(g0 / count))
            output[p + 2] = UInt8(clamping: Int(b0 / count))
        }
        data = output
    }

    // MARK: - 马赛克

    func mosaic(mask: [UInt8], block: Int) {
        let w = width
        let h = height
        let size = max(4, block)
        var output = data

        var by = 0
        while by < h {
            var bx = 0
            while bx < w {
                let x1 = min(w, bx + size)
                let y1 = min(h, by + size)
                var r = 0.0
                var g = 0.0
                var b = 0.0
                var count = 0.0
                for y in by..<y1 {
                    for x in bx..<x1 {
                        let p = (y * w + x) * 4
                        r += Double(data[p])
                        g += Double(data[p + 1])
                        b += Double(data[p + 2])
                        count += 1
                    }
                }
                if count > 0 {
                    let avg = (UInt8(clamping: Int(r / count)),
                               UInt8(clamping: Int(g / count)),
                               UInt8(clamping: Int(b / count)))
                    for y in by..<y1 {
                        for x in bx..<x1 {
                            let idx = y * w + x
                            guard mask[idx] > 40 else { continue }
                            let p = idx * 4
                            output[p] = avg.0
                            output[p + 1] = avg.1
                            output[p + 2] = avg.2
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
              maskBytes.contains(where: { $0 > 40 }) else { return nil }

        switch mode {
        case .heal:
            buffer.heal(mask: maskBytes)
        case .blur:
            buffer.blur(mask: maskBytes, radius: 14)
        case .mosaic:
            buffer.mosaic(mask: maskBytes, block: 16)
        }
        return buffer.makeImage()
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
            ctx.interpolationQuality = .high
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        return ok ? bytes : nil
    }
}
