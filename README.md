# 净水印 WaterClear

iPhone 上的本地去水印小工具：手指涂掉水印，用周围像素把它补回来。

## 三种处理方式

- **智能修复**：从蒙版边界往里逐层推进，每个待填像素取 8 邻域已知像素的距离加权平均（1/d²）。
  纯色墙、天空、渐变底最干净。
- **模糊**：对蒙版内像素做半径 14 的多点采样平均，背景花纹复杂时更自然。
- **马赛克**：16px 分块取均值盖住，最稳但看得出格子。

## 实现要点

- 图片经 `UIGraphicsImageRenderer` 摆正方向并限制最长边 2400px，控制 CPU 时间。
- 蒙版由笔画（归一化坐标 + 相对宽度）渲染成黑白位图，再缩放到图片像素尺寸取灰度。
- 像素处理在 `Task.detached` 里跑，主线程不卡；`CGContext` 直接读写 RGBA8 缓冲区。
- 保存走 `PHPhotoLibrary.requestAuthorization(for: .addOnly)`，原图不动。

## 限制

- 只处理静态图片；GIF、Live Photo、视频不支持。
- 水印压在文字/人脸/细纹上，修复会糊，建议换模糊或马赛克。

## 构建

`xcodebuild -project WaterClear.xcodeproj -scheme WaterClear -configuration Release -sdk iphoneos CODE_SIGNING_ALLOWED=NO build`，CI 打包成未签名 ipa。
