import CoreGraphics
import Flutter
import Photos
import UIKit
import Vision

/// iOS 端侧视觉分析（Apple Vision 图像分类、人脸检测与画质哈希）桥接器。
final class MediaAnalysisBridge: NSObject, FlutterStreamHandler {
  static let methodChannelName = "com.jian.relive/media_analysis"
  static let eventChannelName = "com.jian.relive/media_analysis/events"

  private let queue = DispatchQueue(label: "com.jian.relive.media_analysis", qos: .utility)
  private let imageManager = PHCachingImageManager()
  private var analysisCache: [Int64: [String: Any]] = [:]
  private var eventSink: FlutterEventSink?
  private var scanCancelled = false
  private var isScanning = false

  override init() {
    super.init()
    queue.async {
      self.loadPersistedCache()
    }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "analyzeImageLabels":
      guard let args = call.arguments as? [String: Any],
            let uriString = args["uri"] as? String else {
        result([String]())
        return
      }
      analyzeImageLabels(uriString: uriString, result: result)
    case "startScan":
      let args = call.arguments as? [String: Any]
      let items = args?["items"] as? [[String: Any]] ?? []
      startScan(items: items, result: result)
    case "stopScan":
      scanCancelled = true
      isScanning = false
      result(nil)
    case "getAnalysis":
      let args = call.arguments as? [String: Any]
      let id = (args?["id"] as? NSNumber)?.int64Value
      queue.async {
        let entry = id.flatMap { self.analysisCache[$0] }
        DispatchQueue.main.async { result(entry) }
      }
    case "getAllAnalysis":
      queue.async {
        let mapped = Dictionary(uniqueKeysWithValues: self.analysisCache.map { ("\($0.key)", $0.value) })
        DispatchQueue.main.async { result(mapped) }
      }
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

  private func emitProgress(scanning: Bool, progress: Double, ratePerMinute: Double) {
    DispatchQueue.main.async {
      self.eventSink?([
        "isScanning": scanning,
        "progress": progress,
        "scanRatePerMinute": ratePerMinute,
      ])
    }
  }

  private func analyzeImageLabels(uriString: String, result: @escaping FlutterResult) {
    let identifier = MediaLibraryBridge.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result([String]())
      return
    }

    let options = PHImageRequestOptions()
    options.deliveryMode = .fastFormat
    options.isNetworkAccessAllowed = false

    imageManager.requestImage(
      for: asset,
      targetSize: CGSize(width: 512, height: 512),
      contentMode: .aspectFit,
      options: options
    ) { image, _ in
      guard let cgImage = image?.cgImage else {
        DispatchQueue.main.async { result([String]()) }
        return
      }
      self.queue.async {
        let request = VNClassifyImageRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        var labels: [String] = []
        do {
          try handler.perform([request])
          labels = (request.results ?? [])
            .filter { $0.confidence > 0.75 }
            .prefix(3)
            .map { $0.identifier }
        } catch {
          labels = []
        }
        DispatchQueue.main.async { result(labels) }
      }
    }
  }

  private func startScan(items: [[String: Any]], result: @escaping FlutterResult) {
    if isScanning {
      result(nil)
      return
    }
    isScanning = true
    scanCancelled = false
    result(nil)

    queue.async {
      let photoItems = items.filter { ($0["type"] as? String) == "photo" }
      let total = photoItems.count
      if total == 0 {
        self.isScanning = false
        self.emitProgress(scanning: false, progress: 1.0, ratePerMinute: 0.0)
        return
      }

      let startTime = Date()
      var processed = 0
      for item in photoItems {
        if self.scanCancelled { break }
        guard let id = (item["id"] as? NSNumber)?.int64Value,
              let uriString = item["uri"] as? String else {
          continue
        }
        if self.analysisCache[id] == nil {
          if let entry = self.analyzeSync(id: id, uriString: uriString) {
            self.analysisCache[id] = entry
          }
        }
        processed += 1
        let elapsedMin = max(0.25, Date().timeIntervalSince(startTime) / 60.0)
        let rate = Double(processed) / elapsedMin
        self.emitProgress(scanning: true, progress: Double(processed) / Double(total), ratePerMinute: rate)
        if processed % 20 == 0 {
          self.savePersistedCache()
        }
      }

      self.savePersistedCache()
      self.isScanning = false
      self.emitProgress(scanning: false, progress: 1.0, ratePerMinute: 0.0)
    }
  }

  private func analyzeSync(id: Int64, uriString: String) -> [String: Any]? {
    let identifier = MediaLibraryBridge.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      return nil
    }

    let semaphore = DispatchSemaphore(value: 0)
    var decodedImage: UIImage?
    let options = PHImageRequestOptions()
    options.isSynchronous = true
    options.deliveryMode = .fastFormat
    options.isNetworkAccessAllowed = false

    imageManager.requestImage(
      for: asset,
      targetSize: CGSize(width: 480, height: 480),
      contentMode: .aspectFit,
      options: options
    ) { image, _ in
      decodedImage = image
      semaphore.signal()
    }
    semaphore.wait()

    guard let cgImage = decodedImage?.cgImage else { return nil }
    let dHash = computeDHash(cgImage: cgImage)
    let (exposure, stdDev, blurVariance) = computeImageQualityMetrics(cgImage: cgImage)
    let (faceCount, maxFaceSize) = detectFaces(cgImage: cgImage)

    return [
      "id": id,
      "dHash": dHash,
      "blurVariance": blurVariance,
      "exposureAvg": exposure,
      "solidColorStdDev": stdDev,
      "faceCount": faceCount,
      "maxFaceSize": maxFaceSize,
      "hasClosedEyes": false,
      "timestamp": Int64(Date().timeIntervalSince1970 * 1000),
    ]
  }

  private func detectFaces(cgImage: CGImage) -> (Int, Double) {
    let request = VNDetectFaceRectanglesRequest()
    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    do {
      try handler.perform([request])
      let faces = request.results ?? []
      let maxArea = faces.map { Double($0.boundingBox.width * $0.boundingBox.height) }.max() ?? 0.0
      return (faces.count, maxArea)
    } catch {
      return (0, 0.0)
    }
  }

  private func computeDHash(cgImage: CGImage) -> Int64 {
    let width = 9
    let height = 8
    var pixels = [UInt8](repeating: 0, count: width * height)
    guard let context = CGContext(
      data: &pixels,
      width: width,
      height: height,
      bitsPerComponent: 8,
      bytesPerRow: width,
      space: CGColorSpaceCreateDeviceGray(),
      bitmapInfo: CGImageAlphaInfo.none.rawValue
    ) else { return 0 }

    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
    var hash: Int64 = 0
    for y in 0..<height {
      for x in 0..<(width - 1) {
        let left = pixels[y * width + x]
        let right = pixels[y * width + x + 1]
        if left > right {
          hash |= (1 << (y * 8 + x))
        }
      }
    }
    return hash
  }

  private func computeImageQualityMetrics(cgImage: CGImage) -> (Int, Double, Double) {
    let size = 100
    var gray = [UInt8](repeating: 0, count: size * size)
    guard let context = CGContext(
      data: &gray,
      width: size,
      height: size,
      bitsPerComponent: 8,
      bytesPerRow: size,
      space: CGColorSpaceCreateDeviceGray(),
      bitmapInfo: CGImageAlphaInfo.none.rawValue
    ) else { return (128, 100.0, 0.0) }

    context.draw(cgImage, in: CGRect(x: 0, y: 0, width: size, height: size))

    var sum: Double = 0
    var sqSum: Double = 0
    let count = Double(gray.count)
    for v in gray {
      let dv = Double(v)
      sum += dv
      sqSum += dv * dv
    }
    let mean = sum / count
    let variance = max(0.0, sqSum / count - mean * mean)
    let stdDev = sqrt(variance)

    var lapSum: Double = 0
    var lapValues: [Double] = []
    lapValues.reserveCapacity((size - 2) * (size - 2))
    for y in 1..<(size - 1) {
      for x in 1..<(size - 1) {
        let idx = y * size + x
        let lap = Double(gray[idx - 1]) + Double(gray[idx + 1]) +
          Double(gray[idx - size]) + Double(gray[idx + size]) - 4.0 * Double(gray[idx])
        lapValues.append(lap)
        lapSum += lap
      }
    }
    let lapMean = lapSum / Double(lapValues.count)
    let blurVar = lapValues.reduce(0.0) { acc, v in
      let diff = v - lapMean
      return acc + diff * diff
    } / Double(lapValues.count)

    return (Int(mean), stdDev, blurVar)
  }

  private func cacheFileUrl() -> URL {
    let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
      ?? FileManager.default.temporaryDirectory
    return base.appendingPathComponent("media_analysis_cache.json")
  }

  private func loadPersistedCache() {
    let url = cacheFileUrl()
    guard let data = try? Data(contentsOf: url),
          let raw = try? JSONSerialization.jsonObject(with: data) as? [String: [String: Any]] else {
      return
    }
    var restored: [Int64: [String: Any]] = [:]
    for (key, value) in raw {
      if let id = Int64(key) {
        restored[id] = value
      }
    }
    analysisCache = restored
  }

  private func savePersistedCache() {
    let url = cacheFileUrl()
    let dir = url.deletingLastPathComponent()
    do {
      try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
      let raw = Dictionary(uniqueKeysWithValues: analysisCache.map { ("\($0.key)", $0.value) })
      let data = try JSONSerialization.data(withJSONObject: raw)
      try data.write(to: url, options: .atomic)
    } catch {
      NSLog("MediaAnalysisBridge 保存缓存失败: \(error.localizedDescription)")
    }
  }
}
