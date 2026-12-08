import AVFoundation
import Flutter
import Photos
import UIKit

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
      compressVideo(item: item, result: result)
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

    let targetSize = CGSize(width: maxSizePx, height: maxSizePx)
    imageManager.requestImage(
      for: asset,
      targetSize: targetSize,
      contentMode: .aspectFit,
      options: options
    ) { image, _ in
      self.queue.async {
        guard let image = image else {
          DispatchQueue.main.async {
            result(FlutterError(code: "decode_failed", message: "图片解码失败", details: nil))
          }
          return
        }
        self.emitProgress(mediaId: mediaId, kind: "image", progress: 0.5)
        let clampedQuality = CGFloat(min(95, max(50, quality))) / 100.0
        guard let jpegData = image.jpegData(compressionQuality: clampedQuality) else {
          DispatchQueue.main.async {
            result(FlutterError(code: "encode_failed", message: "JPEG 编码失败", details: nil))
          }
          return
        }

        let tempUrl = FileManager.default.temporaryDirectory
          .appendingPathComponent("img_compress_\(mediaId)_\(Int(Date().timeIntervalSince1970)).jpg")
        do {
          try jpegData.write(to: tempUrl)
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "write_failed", message: error.localizedDescription, details: nil))
          }
          return
        }

        var savedIdentifier: String?
        PHPhotoLibrary.shared().performChanges({
          let req = PHAssetCreationRequest.forAsset()
          req.addResource(with: .photo, fileURL: tempUrl, options: nil)
          savedIdentifier = req.placeholderForCreatedAsset?.localIdentifier
        }) { success, error in
          try? FileManager.default.removeItem(at: tempUrl)
          self.emitProgress(mediaId: mediaId, kind: "image", progress: 1.0)
          DispatchQueue.main.async {
            if success, let newId = savedIdentifier {
              result([
                "uri": "ph:\(newId)",
                "outputSizeBytes": jpegData.count,
              ])
            } else {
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

  private func compressVideo(item: [String: Any], result: @escaping FlutterResult) {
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
    imageManager.requestExportSession(
      forVideo: asset,
      options: options,
      exportPreset: AVAssetExportPresetMediumQuality
    ) { exportSession, _ in
      guard let session = exportSession else {
        DispatchQueue.main.async {
          result(FlutterError(code: "export_unavailable", message: "无法创建视频压缩导出会话", details: nil))
        }
        return
      }

      let outputUrl = FileManager.default.temporaryDirectory
        .appendingPathComponent("vid_compress_\(mediaId)_\(Int(Date().timeIntervalSince1970)).mp4")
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
          DispatchQueue.main.async {
            result(FlutterError(
              code: "compress_failed",
              message: session.error?.localizedDescription ?? "视频压缩失败",
              details: nil
            ))
          }
          return
        }

        let fileSize = (try? FileManager.default.attributesOfItem(atPath: outputUrl.path)[.size] as? Int64) ?? 0
        var savedIdentifier: String?
        PHPhotoLibrary.shared().performChanges({
          let req = PHAssetCreationRequest.forAsset()
          req.addResource(with: .video, fileURL: outputUrl, options: nil)
          savedIdentifier = req.placeholderForCreatedAsset?.localIdentifier
        }) { success, error in
          try? FileManager.default.removeItem(at: outputUrl)
          self.emitProgress(mediaId: mediaId, kind: "video", progress: 1.0)
          DispatchQueue.main.async {
            if success, let newId = savedIdentifier {
              result([
                "uri": "ph:\(newId)",
                "outputSizeBytes": fileSize,
              ])
            } else {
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
