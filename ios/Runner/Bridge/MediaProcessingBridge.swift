import AVFoundation
import Flutter
import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

/// iOS 图片与视频压缩导出桥接器。
final class MediaProcessingBridge: NSObject, FlutterStreamHandler {
  static let methodChannelName = "com.jian.relive/media_processing"
  static let eventChannelName = "com.jian.relive/media_processing/events"

  private let queue = DispatchQueue(label: "com.jian.relive.media_processing", qos: .userInitiated)
  private let imageManager = PHCachingImageManager()
  private var eventSink: FlutterEventSink?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "compressImage":
      guard let args = call.arguments as? [String: Any],
            let item = args["item"] as? [String: Any] else {
        result(FlutterError(code: "invalid_args", message: "缺少图片压缩参数", details: nil))
        return
      }
      let maxSizePx = (args["maxSizePx"] as? NSNumber)?.intValue ?? 1920
      let quality = (args["quality"] as? NSNumber)?.intValue ?? 80
      compressImage(item: item, maxSizePx: maxSizePx, quality: quality, result: result)
    case "compressVideo":
      guard let args = call.arguments as? [String: Any],
            let item = args["item"] as? [String: Any] else {
        result(FlutterError(code: "invalid_args", message: "缺少视频压缩参数", details: nil))
        return
      }
      let targetVideoBitrate = (args["targetVideoBitrate"] as? NSNumber)?.intValue
      compressVideo(item: item, targetVideoBitrate: targetVideoBitrate, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    eventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    eventSink = nil
    return nil
  }

  private func emitProgress(mediaId: Int64, kind: String, progress: Double) {
    DispatchQueue.main.async {
      self.eventSink?([
        "mediaId": mediaId,
        "kind": kind,
        "progress": min(1.0, max(0.0, progress)),
      ])
    }
  }

  private func compressImage(
    item: [String: Any],
    maxSizePx: Int,
    quality: Int,
    result: @escaping FlutterResult
  ) {
    let mediaId = (item["id"] as? NSNumber)?.int64Value ?? 0
    guard let uriString = item["uri"] as? String else {
      result(FlutterError(code: "invalid_args", message: "缺少图片 URI", details: nil))
      return
    }
    let identifier = MediaLibraryBridge.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(FlutterError(code: "not_found", message: "未找到目标图片", details: nil))
      return
    }

    let options = PHImageRequestOptions()
    options.deliveryMode = .highQualityFormat
    options.isNetworkAccessAllowed = true
    options.resizeMode = .exact

    let targetSize: CGSize
    if maxSizePx <= 0 || maxSizePx >= 1_000_000 {
      targetSize = PHImageManagerMaximumSize
    } else {
      targetSize = CGSize(width: maxSizePx, height: maxSizePx)
    }

    let replyLock = NSLock()
    var didReply = false
    func replyOnce(_ block: () -> Void) {
      replyLock.lock()
      let alreadyReplied = didReply
      didReply = true
      replyLock.unlock()
      if !alreadyReplied {
        block()
      }
    }

    imageManager.requestImage(
      for: asset,
      targetSize: targetSize,
      contentMode: .aspectFit,
      options: options
    ) { image, info in
      let isDegraded = (info?[PHImageResultIsDegradedKey] as? NSNumber)?.boolValue ?? false
      if isDegraded {
        return
      }

      self.queue.async {
        guard let image = image else {
          replyOnce {
            self.emitProgress(mediaId: mediaId, kind: "image", progress: 0.0)
            DispatchQueue.main.async {
              result(FlutterError(code: "decode_failed", message: "图片解码失败", details: nil))
            }
          }
          return
        }

        self.emitProgress(mediaId: mediaId, kind: "image", progress: 0.5)
        let clampedQuality = CGFloat(min(95, max(50, quality))) / 100.0
        guard let normalizedCgImage = self.normalizedCGImage(from: image) else {
          replyOnce {
            self.emitProgress(mediaId: mediaId, kind: "image", progress: 0.0)
            DispatchQueue.main.async {
              result(FlutterError(code: "encode_failed", message: "图片方向归一化失败", details: nil))
            }
          }
          return
        }

        let tempUrl = FileManager.default.temporaryDirectory
          .appendingPathComponent("img_compress_\(mediaId)_\(UUID().uuidString).jpg")
        let sourceProperties = self.loadImageMetadata(for: asset)
        guard self.writeJpeg(
          cgImage: normalizedCgImage,
          to: tempUrl,
          quality: clampedQuality,
          sourceProperties: sourceProperties
        ) else {
          try? FileManager.default.removeItem(at: tempUrl)
          replyOnce {
            self.emitProgress(mediaId: mediaId, kind: "image", progress: 0.0)
            DispatchQueue.main.async {
              result(FlutterError(code: "encode_failed", message: "JPEG 编码写入失败", details: nil))
            }
          }
          return
        }

        let outputAttrs = try? FileManager.default.attributesOfItem(atPath: tempUrl.path)
        let outputSizeBytes = (outputAttrs?[.size] as? NSNumber)?.int64Value ?? 0

        var placeholder: PHObjectPlaceholder?
        PHPhotoLibrary.shared().performChanges({
          let req = PHAssetCreationRequest.forAsset()
          req.addResource(with: .photo, fileURL: tempUrl, options: nil)
          req.creationDate = asset.creationDate
          req.location = asset.location
          placeholder = req.placeholderForCreatedAsset
        }) { success, error in
          try? FileManager.default.removeItem(at: tempUrl)
          replyOnce {
            if success, let newId = placeholder?.localIdentifier {
              self.emitProgress(mediaId: mediaId, kind: "image", progress: 1.0)
              DispatchQueue.main.async {
                result([
                  "uri": "ph:\(newId)",
                  "outputSizeBytes": outputSizeBytes,
                ])
              }
            } else {
              self.emitProgress(mediaId: mediaId, kind: "image", progress: 0.0)
              DispatchQueue.main.async {
                result(FlutterError(
                  code: "save_failed",
                  message: error?.localizedDescription ?? "保存压缩图片失败",
                  details: nil
                ))
              }
            }
          }
        }
      }
    }
  }

  private func loadImageMetadata(for asset: PHAsset) -> [CFString: Any]? {
    let options = PHImageRequestOptions()
    options.version = .current
    options.deliveryMode = .highQualityFormat
    options.isNetworkAccessAllowed = false
    options.isSynchronous = true

    var metadata: [CFString: Any]?
    imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
      guard let data = data,
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] else {
        return
      }
      metadata = properties
    }
    return metadata
  }

  private func normalizedCGImage(from image: UIImage) -> CGImage? {
    if image.imageOrientation == .up, let cgImage = image.cgImage {
      return cgImage
    }
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1.0
    format.opaque = true
    let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
    let rendered = renderer.image { _ in
      image.draw(in: CGRect(origin: .zero, size: image.size))
    }
    return rendered.cgImage
  }

  private func writeJpeg(
    cgImage: CGImage,
    to url: URL,
    quality: CGFloat,
    sourceProperties: [CFString: Any]?
  ) -> Bool {
    guard let destination = CGImageDestinationCreateWithURL(
      url as CFURL,
      UTType.jpeg.identifier as CFString,
      1,
      nil
    ) else {
      return false
    }

    var properties: [CFString: Any] = [:]
    if let sourceProperties = sourceProperties {
      for key in [kCGImagePropertyExifDictionary, kCGImagePropertyTIFFDictionary, kCGImagePropertyGPSDictionary] {
        if let value = sourceProperties[key] {
          properties[key] = value
        }
      }
    }
    if var tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any] {
      tiff[kCGImagePropertyTIFFOrientation] = 1
      properties[kCGImagePropertyTIFFDictionary] = tiff
    }
    properties[kCGImagePropertyOrientation] = 1
    properties[kCGImageDestinationLossyCompressionQuality] = quality

    CGImageDestinationAddImage(destination, cgImage, properties as CFDictionary)
    return CGImageDestinationFinalize(destination)
  }

  private func exportPreset(for targetVideoBitrate: Int?) -> String {
    guard let bitrate = targetVideoBitrate, bitrate > 0 else {
      return AVAssetExportPresetMediumQuality
    }
    switch bitrate {
    case ...1_500_000:
      return AVAssetExportPresetLowQuality
    case ...4_000_000:
      return AVAssetExportPresetMediumQuality
    case ...10_000_000:
      return AVAssetExportPreset1280x720
    default:
      return AVAssetExportPreset1920x1080
    }
  }

  private func compressVideo(
    item: [String: Any],
    targetVideoBitrate: Int?,
    result: @escaping FlutterResult
  ) {
    let mediaId = (item["id"] as? NSNumber)?.int64Value ?? 0
    guard let uriString = item["uri"] as? String else {
      result(FlutterError(code: "invalid_args", message: "缺少视频 URI", details: nil))
      return
    }
    let identifier = MediaLibraryBridge.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(FlutterError(code: "not_found", message: "未找到目标视频", details: nil))
      return
    }

    let options = PHVideoRequestOptions()
    options.isNetworkAccessAllowed = true
    let preset = exportPreset(for: targetVideoBitrate)
    imageManager.requestExportSession(
      forVideo: asset,
      options: options,
      exportPreset: preset
    ) { exportSession, _ in
      guard let session = exportSession else {
        self.emitProgress(mediaId: mediaId, kind: "video", progress: 0.0)
        DispatchQueue.main.async {
          result(FlutterError(code: "export_unavailable", message: "无法创建视频压缩导出会话", details: nil))
        }
        return
      }

      let outputUrl = FileManager.default.temporaryDirectory
        .appendingPathComponent("vid_compress_\(mediaId)_\(UUID().uuidString).mp4")
      session.outputURL = outputUrl
      session.outputFileType = .mp4
      session.shouldOptimizeForNetworkUse = true

      let timer = DispatchSource.makeTimerSource(queue: self.queue)
      timer.schedule(deadline: .now(), repeating: .milliseconds(300))
      timer.setEventHandler {
        self.emitProgress(mediaId: mediaId, kind: "video", progress: Double(session.progress))
      }
      timer.resume()

      session.exportAsynchronously {
        timer.cancel()
        guard session.status == .completed else {
          try? FileManager.default.removeItem(at: outputUrl)
          self.emitProgress(mediaId: mediaId, kind: "video", progress: 0.0)
          DispatchQueue.main.async {
            result(FlutterError(
              code: "compress_failed",
              message: session.error?.localizedDescription ?? "视频压缩失败",
              details: nil
            ))
          }
          return
        }

        let fileAttrs = try? FileManager.default.attributesOfItem(atPath: outputUrl.path)
        let fileSize = (fileAttrs?[.size] as? NSNumber)?.int64Value ?? 0
        var placeholder: PHObjectPlaceholder?
        PHPhotoLibrary.shared().performChanges({
          let req = PHAssetCreationRequest.forAsset()
          req.addResource(with: .video, fileURL: outputUrl, options: nil)
          req.creationDate = asset.creationDate
          req.location = asset.location
          placeholder = req.placeholderForCreatedAsset
        }) { success, error in
          try? FileManager.default.removeItem(at: outputUrl)
          DispatchQueue.main.async {
            if success, let newId = placeholder?.localIdentifier {
              self.emitProgress(mediaId: mediaId, kind: "video", progress: 1.0)
              result([
                "uri": "ph:\(newId)",
                "outputSizeBytes": fileSize,
              ])
            } else {
              self.emitProgress(mediaId: mediaId, kind: "video", progress: 0.0)
              result(FlutterError(
                code: "save_failed",
                message: error?.localizedDescription ?? "保存压缩视频失败",
                details: nil
              ))
            }
          }
        }
      }
    }
  }
}
