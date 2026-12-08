import CoreGraphics
import CoreImage
import Flutter
import ImageIO
import Photos
import UIKit
import Vision

/// iOS 端侧视觉分析（Apple Vision 图像分类、人脸关键点闭眼检测与画质哈希）桥接器。
final class MediaAnalysisBridge: NSObject, FlutterStreamHandler {
  static let methodChannelName = "com.jian.relive/media_analysis"
  static let eventChannelName = "com.jian.relive/media_analysis/events"

  private let scanQueue = DispatchQueue(label: "com.jian.relive.media_analysis.scan", qos: .utility)
  private let labelQueue = DispatchQueue(label: "com.jian.relive.media_analysis.label", qos: .userInitiated)
  private let stateLock = NSLock()
  private let ciContext = CIContext()
  private let imageManager = PHCachingImageManager()

  private var analysisCache: [Int64: [String: Any]] = [:]
  private var failedIds: Set<Int64> = []
  private var eventSink: FlutterEventSink?
  private var scanGeneration: UInt64 = 0
  private var isScanning = false
  private var labelMap: [String: [String: String]]?

  override init() {
    super.init()
    scanQueue.async {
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
      let languageCode = (args["languageCode"] as? String) ?? "en"
      analyzeImageLabels(uriString: uriString, languageCode: languageCode, result: result)
    case "startScan":
      let args = call.arguments as? [String: Any]
      let items = args?["items"] as? [[String: Any]] ?? []
      startScan(items: items, result: result)
    case "stopScan":
      stopScan()
      result(nil)
    case "getAnalysis":
      let args = call.arguments as? [String: Any]
      let id = (args?["id"] as? NSNumber)?.int64Value
      stateLock.lock()
      let entry = id.flatMap { analysisCache[$0] }
      stateLock.unlock()
      result(entry)
    case "getAllAnalysis":
      stateLock.lock()
      let mapped = Dictionary(uniqueKeysWithValues: analysisCache.map { ("\($0.key)", $0.value) })
      stateLock.unlock()
      result(mapped)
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

  private func analyzeImageLabels(uriString: String, languageCode: String, result: @escaping FlutterResult) {
    labelQueue.async {
      let identifier = MediaLibraryBridge.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
        DispatchQueue.main.async { result([String]()) }
        return
      }

      let options = PHImageRequestOptions()
      options.deliveryMode = .fastFormat
      options.isNetworkAccessAllowed = false

      self.imageManager.requestImage(
        for: asset,
        targetSize: CGSize(width: 512, height: 512),
        contentMode: .aspectFit,
        options: options
      ) { image, info in
        if (info?[PHImageResultIsDegradedKey] as? Bool) == true && image == nil {
          return
        }
        guard let uiImage = image,
              let cgImage = self.resolveCGImage(from: uiImage) else {
          DispatchQueue.main.async { result([String]()) }
          return
        }
        let orientation = Self.cgImageOrientation(from: uiImage.imageOrientation)
        self.labelQueue.async {
          let dict = self.ensureLabelMapLoaded()
          let request = VNClassifyImageRequest()
          let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
          var labels: [String] = []
          do {
            try handler.perform([request])
            labels = (request.results ?? [])
              .filter { $0.confidence > 0.75 }
              .sorted { $0.confidence > $1.confidence }
              .prefix(3)
              .map { obs in
                let rawKey = obs.identifier.replacingOccurrences(of: "_", with: " ")
                if languageCode == "en" {
                  return rawKey
                }
                return dict[rawKey.lowercased()]?[languageCode] ?? rawKey
              }
          } catch {
            labels = []
          }
          DispatchQueue.main.async { result(labels) }
        }
      }
    }
  }

  private func startScan(items: [[String: Any]], result: @escaping FlutterResult) {
    stateLock.lock()
    if isScanning {
      stateLock.unlock()
      result(nil)
      return
    }
    isScanning = true
    scanGeneration &+= 1
    let myGeneration = scanGeneration
    stateLock.unlock()

    result(nil)

    scanQueue.async {
      let photoItems = items.filter { ($0["type"] as? String) == "photo" }
      let total = photoItems.count
      if total == 0 {
        self.finishScanIfCurrent(generation: myGeneration)
        return
      }

      var pendingItems: [(Int64, String)] = []
      var alreadyAnalyzed = 0
      self.stateLock.lock()
      for item in photoItems {
        guard let id = (item["id"] as? NSNumber)?.int64Value,
              let uriString = item["uri"] as? String else {
          continue
        }
        if self.analysisCache[id] != nil || self.failedIds.contains(id) {
          alreadyAnalyzed += 1
        } else {
          pendingItems.append((id, uriString))
        }
      }
      self.stateLock.unlock()

      self.emitProgress(scanning: true, progress: Double(alreadyAnalyzed) / Double(total), ratePerMinute: 0.0)
      if pendingItems.isEmpty {
        self.finishScanIfCurrent(generation: myGeneration)
        return
      }

      let startTime = Date()
      var lastEmitTime = Date.distantPast
      var newlyProcessed = 0
      var smoothedRate = 0.0

      for (id, uriString) in pendingItems {
        if !self.isCurrentScan(generation: myGeneration) { break }
        autoreleasepool {
          if let entry = self.analyzeSync(id: id, uriString: uriString) {
            self.stateLock.lock()
            self.analysisCache[id] = entry
            self.stateLock.unlock()
          } else {
            self.stateLock.lock()
            self.failedIds.insert(id)
            self.stateLock.unlock()
          }
        }
        newlyProcessed += 1
        let now = Date()
        let elapsedSec = now.timeIntervalSince(startTime)
        if newlyProcessed >= 3 && elapsedSec >= 1.0 {
          let rawRate = Double(newlyProcessed) / max(1.0 / 60.0, elapsedSec / 60.0)
          smoothedRate = smoothedRate == 0.0 ? rawRate : (smoothedRate * 0.7 + rawRate * 0.3)
        }
        if now.timeIntervalSince(lastEmitTime) >= 0.25 || newlyProcessed == pendingItems.count {
          let totalDone = alreadyAnalyzed + newlyProcessed
          self.emitProgress(
            scanning: true,
            progress: min(1.0, Double(totalDone) / Double(total)),
            ratePerMinute: smoothedRate
          )
          lastEmitTime = now
        }
        if newlyProcessed % 20 == 0 {
          self.savePersistedCache()
        }
      }

      self.savePersistedCache()
      self.finishScanIfCurrent(generation: myGeneration)
    }
  }

  private func stopScan() {
    stateLock.lock()
    let wasScanning = isScanning
    scanGeneration &+= 1
    isScanning = false
    stateLock.unlock()
    if wasScanning {
      emitProgress(scanning: false, progress: 0.0, ratePerMinute: 0.0)
    }
  }

  private func isCurrentScan(generation: UInt64) -> Bool {
    stateLock.lock()
    let valid = isScanning && scanGeneration == generation
    stateLock.unlock()
    return valid
  }

  private func finishScanIfCurrent(generation: UInt64) {
    stateLock.lock()
    let shouldFinish = scanGeneration == generation
    if shouldFinish {
      isScanning = false
    }
    stateLock.unlock()
    if shouldFinish {
      emitProgress(scanning: false, progress: 1.0, ratePerMinute: 0.0)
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

    guard let uiImage = decodedImage,
          let cgImage = resolveCGImage(from: uiImage) else { return nil }
    let orientation = Self.cgImageOrientation(from: uiImage.imageOrientation)
    let dHash = computeDHash(cgImage: cgImage)
    let (exposure, stdDev, blurVariance) = computeImageQualityMetrics(cgImage: cgImage)
    let (faceCount, maxFaceSize, hasClosedEyes) = detectFaces(cgImage: cgImage, orientation: orientation)

    return [
      "id": id,
      "dHash": dHash,
      "blurVariance": blurVariance,
      "exposureAvg": exposure,
      "solidColorStdDev": stdDev,
      "faceCount": faceCount,
      "maxFaceSize": maxFaceSize,
      "hasClosedEyes": hasClosedEyes,
      "timestamp": Int64(Date().timeIntervalSince1970 * 1000),
    ]
  }

  private func detectFaces(cgImage: CGImage, orientation: CGImagePropertyOrientation) -> (Int, Double, Bool) {
    let request = VNDetectFaceLandmarksRequest()
    let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation, options: [:])
    do {
      try handler.perform([request])
      let faces = request.results ?? []
      var maxArea = 0.0
      var hasClosedEyes = false
      for face in faces {
        let area = Double(face.boundingBox.width * face.boundingBox.height)
        if area > maxArea {
          maxArea = area
        }
        if area >= 0.04,
           let leftEye = face.landmarks?.leftEye,
           let rightEye = face.landmarks?.rightEye {
          let leftEar = Self.eyeAspectRatio(leftEye.normalizedPoints)
          let rightEar = Self.eyeAspectRatio(rightEye.normalizedPoints)
          if leftEar < 0.18 && rightEar < 0.18 {
            hasClosedEyes = true
          }
        }
      }
      return (faces.count, maxArea, hasClosedEyes)
    } catch {
      return (0, 0.0, false)
    }
  }

  private static func eyeAspectRatio(_ points: [CGPoint]) -> Double {
    guard points.count >= 4 else { return 1.0 }
    var minX = Double.greatestFiniteMagnitude
    var maxX = -Double.greatestFiniteMagnitude
    var minY = Double.greatestFiniteMagnitude
    var maxY = -Double.greatestFiniteMagnitude
    for p in points {
      minX = min(minX, Double(p.x))
      maxX = max(maxX, Double(p.x))
      minY = min(minY, Double(p.y))
      maxY = max(maxY, Double(p.y))
    }
    let width = max(0.0001, maxX - minX)
    return (maxY - minY) / width
  }

  private func resolveCGImage(from image: UIImage) -> CGImage? {
    if let cg = image.cgImage {
      return cg
    }
    if let ci = image.ciImage {
      return ciContext.createCGImage(ci, from: ci.extent)
    }
    return nil
  }

  private static func cgImageOrientation(from orientation: UIImage.Orientation) -> CGImagePropertyOrientation {
    switch orientation {
    case .up: return .up
    case .down: return .down
    case .left: return .left
    case .right: return .right
    case .upMirrored: return .upMirrored
    case .downMirrored: return .downMirrored
    case .leftMirrored: return .leftMirrored
    case .rightMirrored: return .rightMirrored
    @unknown default: return .up
    }
  }

  private func ensureLabelMapLoaded() -> [String: [String: String]] {
    stateLock.lock()
    if let cached = labelMap {
      stateLock.unlock()
      return cached
    }
    stateLock.unlock()

    var loaded: [String: [String: String]] = [:]
    let lookupKey = FlutterDartProject.lookupKey(forAsset: "assets/imagenet_labels_localized.json")
    if let path = Bundle.main.path(forResource: lookupKey, ofType: nil),
       let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
       let json = try? JSONSerialization.jsonObject(with: data) as? [String: [String: String]] {
      loaded = json
    }

    stateLock.lock()
    labelMap = loaded
    stateLock.unlock()
    return loaded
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
    stateLock.lock()
    analysisCache = restored
    stateLock.unlock()
  }

  private func savePersistedCache() {
    let url = cacheFileUrl()
    let dir = url.deletingLastPathComponent()
    do {
      try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
      stateLock.lock()
      let raw = Dictionary(uniqueKeysWithValues: analysisCache.map { ("\($0.key)", $0.value) })
      stateLock.unlock()
      let data = try JSONSerialization.data(withJSONObject: raw)
      try data.write(to: url, options: .atomic)
    } catch {
      NSLog("MediaAnalysisBridge 保存缓存失败: \(error.localizedDescription)")
    }
  }
}
