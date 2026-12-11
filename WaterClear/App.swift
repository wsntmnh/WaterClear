import SwiftUI
import PhotosUI

@main
struct WaterClearApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

struct EditingImage: Identifiable {
    let id = UUID()
    let image: UIImage
}

struct ContentView: View {
    @State private var pickerItem: PhotosPickerItem?
    @State private var editing: EditingImage?
    @State private var loading = false
    @State private var hint = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    intro
                    pickButton
                    steps
                    limits
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("净水印")
            .navigationBarTitleDisplayMode(.large)
            .fullScreenCover(item: $editing) { item in
                EditorView(image: item.image)
            }
            .onChange(of: pickerItem) { item in
                guard let item else { return }
                load(item)
            }
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("涂一下，水印就没了")
                .font(.system(size: 22, weight: .bold))
            Text("手指在照片上把水印涂掉，App 用周围的像素把它补回来。全部在手机本地算，图片不会上传。")
                .font(.system(size: 14))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var pickButton: some View {
        PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
            HStack(spacing: 10) {
                if loading {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 17, weight: .semibold))
                }
                Text(loading ? "正在载入…" : "从相册选一张图")
                    .font(.system(size: 17, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color(red: 0.05, green: 0.47, blue: 0.42))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .disabled(loading)
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("怎么用")
                .font(.system(size: 16, weight: .semibold))
            stepRow(index: 1, title: "选图", detail: "从相册挑一张带水印的照片，超过 2400px 会自动缩到 2400px。")
            stepRow(index: 2, title: "涂掉水印", detail: "手指划过水印，笔刷比水印稍粗一点，涂满不留边。")
            stepRow(index: 3, title: "选处理方式", detail: "纯色、渐变背景用「智能修复」；花纹复杂用「模糊」；拿不准用「马赛克」。")
            stepRow(index: 4, title: "存回相册", detail: "处理结果点右上角保存，原图不会被动。")
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func stepRow(index: Int, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text("\(index)")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 22, height: 22)
                .background(Color(red: 0.05, green: 0.47, blue: 0.42))
                .clipShape(Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var limits: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("说明")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("· 修复靠的是周围像素，水印压在纯色墙、天空、渐变背景上效果最好。")
            Text("· 水印盖在文字、人脸或细密纹理上，补出来会糊，可以换「模糊」或「马赛克」。")
            Text("· 只处理图片，GIF、Live Photo 和视频不支持。")
        }
        .font(.system(size: 12.5))
        .foregroundStyle(.secondary)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func load(_ item: PhotosPickerItem) {
        loading = true
        hint = ""
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self) else {
                loading = false
                hint = "这张图读不出来，换一张试试"
                return
            }
            // 解码和缩放都放到后台，主线程只负责露面
            let prepared = await Task.detached(priority: .userInitiated) {
                ImageLoader.thumbnail(from: data)
            }.value

            loading = false
            guard let prepared else {
                hint = "这张图读不出来，换一张试试"
                return
            }
            editing = EditingImage(image: prepared)
            pickerItem = nil
        }
    }
}
