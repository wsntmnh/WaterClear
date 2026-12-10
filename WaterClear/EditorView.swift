import SwiftUI
import Photos

struct Stroke: Identifiable {
    let id = UUID()
    var points: [CGPoint]   // 归一化 0…1
    var width: CGFloat      // 相对图片宽度的比例
}

struct EditorView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var image: UIImage
    @State private var strokes: [Stroke] = []
    @State private var mode: EraseMode = .heal
    @State private var brush: CGFloat = 26
    @State private var result: UIImage?
    @State private var busy = false
    @State private var drawing = false
    @State private var comparing = false
    @State private var toast = ""

    init(image: UIImage) {
        _image = State(initialValue: image.prepared(maxDimension: 2400))
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            canvasArea
            controls
        }
        .background(Color(.systemGroupedBackground))
        .overlay(alignment: .bottom) {
            if !toast.isEmpty {
                Text(toast)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.78))
                    .clipShape(Capsule())
                    .padding(.bottom, 210)
                    .transition(.opacity)
            }
        }
    }

    // MARK: - 顶栏

    private var topBar: some View {
        HStack {
            Button("取消") { dismiss() }
                .font(.system(size: 15))
            Spacer()
            Text("去水印")
                .font(.system(size: 16, weight: .semibold))
            Spacer()
            Button {
                save()
            } label: {
                Text("保存")
                    .font(.system(size: 15, weight: .semibold))
            }
            .disabled(result == nil || busy)
            .opacity(result == nil || busy ? 0.35 : 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial)
    }

    // MARK: - 画布

    private var canvasArea: some View {
        GeometryReader { geo in
            let rect = fittedRect(imageSize: displayed.size, in: geo.size)

            ZStack {
                Image(uiImage: comparing ? image : displayed)
                    .resizable()
                    .scaledToFit()
                    .frame(width: geo.size.width, height: geo.size.height)

                if result == nil {
                    Canvas { ctx, _ in
                        for stroke in strokes {
                            let points = stroke.points.map {
                                CGPoint(x: rect.minX + $0.x * rect.width,
                                        y: rect.minY + $0.y * rect.height)
                            }
                            let lineWidth = max(2, stroke.width * rect.width)
                            var path = Path()
                            if points.count == 1, let only = points.first {
                                path.addEllipse(in: CGRect(x: only.x - lineWidth / 2,
                                                           y: only.y - lineWidth / 2,
                                                           width: lineWidth,
                                                           height: lineWidth))
                            } else {
                                path.addLines(points)
                            }
                            ctx.stroke(path,
                                       with: .color(Color(red: 0.2, green: 0.95, blue: 0.62).opacity(0.32)),
                                       style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                        }
                    }
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                guard rect.width > 0 else { return }
                                let p = CGPoint(x: (value.location.x - rect.minX) / rect.width,
                                                y: (value.location.y - rect.minY) / rect.height)
                                guard p.x >= -0.02, p.x <= 1.02, p.y >= -0.02, p.y <= 1.02 else { return }
                                if !drawing {
                                    drawing = true
                                    strokes.append(Stroke(points: [p], width: brush / rect.width))
                                } else if let last = strokes.last, let anchor = last.points.last {
                                    let dx = (p.x - anchor.x) * rect.width
                                    let dy = (p.y - anchor.y) * rect.height
                                    if hypot(dx, dy) > 1.5 {
                                        strokes[strokes.count - 1].points.append(p)
                                    }
                                }
                            }
                            .onEnded { _ in drawing = false }
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .topTrailing) {
                if result != nil {
                    Button {
                        result = nil
                        toast = "回到编辑状态"
                    } label: {
                        Label("重涂", systemImage: "pencil.tip")
                            .font(.system(size: 12.5, weight: .medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.regularMaterial)
                            .clipShape(Capsule())
                    }
                    .padding(10)
                }
            }
            .onLongPressGesture(minimumDuration: 0.15, pressing: { pressing in
                comparing = pressing && result != nil
            }, perform: {})
        }
    }

    private var displayed: UIImage {
        result ?? image
    }

    // MARK: - 底部控制

    private var controls: some View {
        VStack(spacing: 14) {
            Picker("处理方式", selection: $mode) {
                ForEach(EraseMode.allCases) { option in
                    Text(option.title).tag(option)
                }
            }
            .pickerStyle(.segmented)

            Text(mode.hint)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 12) {
                Image(systemName: "scribble")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Slider(value: $brush, in: 8...90)
                Text("\(Int(brush))")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, alignment: .trailing)
            }

            HStack(spacing: 12) {
                Button {
                    if !strokes.isEmpty { strokes.removeLast() }
                } label: {
                    Text("撤销")
                        .font(.system(size: 14, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(strokes.isEmpty || busy)

                Button {
                    strokes.removeAll()
                    result = nil
                } label: {
                    Text("清空")
                        .font(.system(size: 14, weight: .medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(strokes.isEmpty || busy)

                Button {
                    start()
                } label: {
                    HStack(spacing: 6) {
                        if busy {
                            ProgressView().tint(.white).controlSize(.small)
                        }
                        Text(busy ? "修复中…" : "去除水印")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(red: 0.05, green: 0.47, blue: 0.42))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .disabled(busy)
            }
        }
        .padding(16)
        .background(.regularMaterial)
    }

    // MARK: - 动作

    private func start() {
        guard !busy else { return }
        guard !strokes.isEmpty else {
            toast = "先用手指把水印涂掉"
            return
        }
        let mask = renderMask()
        let source = image
        let targetMode = mode
        busy = true
        toast = ""

        Task {
            let output = await Task.detached(priority: .userInitiated) {
                WaterClear.process(image: source, mask: mask, mode: targetMode)
            }.value

            busy = false
            if let output {
                result = output
                strokes.removeAll()
                toast = "看看效果，不满意点「重涂」"
            } else {
                toast = "没涂到有效区域，再涂一次试试"
            }
        }
    }

    private func save() {
        guard let result else { return }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                Task { @MainActor in toast = "没有相册写入权限：设置 → 净水印 → 照片" }
                return
            }
            UIImageWriteToSavedPhotosAlbum(result, nil, nil, nil)
            Task { @MainActor in toast = "已保存到相册" }
        }
    }

    // MARK: - 蒙版渲染

    private func renderMask() -> UIImage {
        let size = image.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let cg = ctx.cgContext
            cg.setLineCap(.round)
            cg.setLineJoin(.round)
            UIColor.white.setStroke()
            for stroke in strokes {
                let lineWidth = max(2, stroke.width * size.width)
                cg.setLineWidth(lineWidth)
                let points = stroke.points.map { CGPoint(x: $0.x * size.width, y: $0.y * size.height) }
                if points.count == 1, let only = points.first {
                    cg.setFillColor(UIColor.white.cgColor)
                    cg.fillEllipse(in: CGRect(x: only.x - lineWidth / 2,
                                              y: only.y - lineWidth / 2,
                                              width: lineWidth,
                                              height: lineWidth))
                } else {
                    cg.beginPath()
                    cg.move(to: points[0])
                    for p in points.dropFirst() { cg.addLine(to: p) }
                    cg.strokePath()
                }
            }
        }
    }

    private func fittedRect(imageSize: CGSize, in box: CGSize) -> CGRect {
        guard imageSize.width > 0, imageSize.height > 0, box.width > 0, box.height > 0 else { return .zero }
        let scale = min(box.width / imageSize.width, box.height / imageSize.height)
        let w = imageSize.width * scale
        let h = imageSize.height * scale
        return CGRect(x: (box.width - w) / 2, y: (box.height - h) / 2, width: w, height: h)
    }
}

extension UIImage {
    /// 摆正方向 + 限制最长边，避免大图算太久
    func prepared(maxDimension: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        let scale = longest > maxDimension ? maxDimension / longest : 1
        let target = CGSize(width: max(1, (size.width * scale).rounded()),
                            height: max(1, (size.height * scale).rounded()))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
