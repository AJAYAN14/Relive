import AVFoundation
import Flutter
import ImageIO
import Photos
import UIKit
import UniformTypeIdentifiers

/// iOS 媒体库查询、缩略图按需解码、EXIF 读取、系统删除确认与分享桥接器。
final class MediaLibraryBridge: NSObject, FlutterStreamHandler {
  static let channelName = "com.jian.relive/media_library"
  static let motionEventChannelName = "com.jian.relive/media_library/motion_events"

  private let queue = DispatchQueue(label: "com.jian.relive.media_library", qos: .userInitiated)
  private let albumMutationLock = NSLock()
  private let imageManager = PHCachingImageManager()
  private var motionEventSink: FlutterEventSink?

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "fetchAllMedia":
      queue.async {
        let items = self.queryAllMedia()
        DispatchQueue.main.async { result(items) }
      }
    case "loadExif":
      guard let args = call.arguments as? [String: Any] else {
        result(FlutterError(code: "invalid_args", message: "缺少媒体参数", details: nil))
        return
      }
      loadExif(rawItem: args, result: result)
    case "loadThumbnail":
      guard let args = call.arguments as? [String: Any],
            let uriString = args["uri"] as? String else {
        result(nil)
        return
      }
      let width = max(32, min(2048, (args["width"] as? NSNumber)?.intValue ?? 256))
      let height = max(32, min(2048, (args["height"] as? NSNumber)?.intValue ?? 256))
      loadThumbnail(uriString: uriString, width: width, height: height, result: result)
    case "loadVideoDurationMs":
      guard let args = call.arguments as? [String: Any],
            let uriString = args["uri"] as? String else {
        result(nil)
        return
      }
      loadVideoDurationMs(uriString: uriString, result: result)
    case "moveMedia":
      guard let args = call.arguments as? [String: Any],
            let items = args["items"] as? [[String: Any]],
            let destinationFolder = args["destinationFolder"] as? String else {
        result(FlutterError(code: "invalid_args", message: "缺少移动参数", details: nil))
        return
      }
      moveMedia(items: items, destinationFolder: destinationFolder, result: result)
    case "deleteMedia":
      guard let args = call.arguments as? [String: Any],
            let uris = args["uris"] as? [String] else {
        result(FlutterError(code: "invalid_args", message: "缺少删除参数", details: nil))
        return
      }
      deleteMedia(uriStrings: uris, result: result)
    case "shareMedia":
      guard let args = call.arguments as? [String: Any],
            let uriString = args["uri"] as? String else {
        result(FlutterError(code: "invalid_args", message: "缺少分享参数", details: nil))
        return
      }
      shareMedia(uriString: uriString, result: result)
    case "extractMotionPhotoVideo":
      guard let args = call.arguments as? [String: Any],
            let uriString = args["uri"] as? String else {
        result(nil)
        return
      }
      extractLivePhotoVideo(uriString: uriString, result: result)
    case "resolvePlayableVideoUri":
      guard let args = call.arguments as? [String: Any],
            let uriString = args["uri"] as? String else {
        result(nil)
        return
      }
      resolvePlayableVideoUri(uriString: uriString, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    motionEventSink = events
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    motionEventSink = nil
    return nil
  }

  static func localIdentifier(from uriString: String) -> String {
    if uriString.hasPrefix("ph:///") {
      return String(uriString.dropFirst("ph:///".count))
    }
    if uriString.hasPrefix("ph://") {
      let body = String(uriString.dropFirst("ph://".count))
      if let slashIndex = body.firstIndex(of: "/") {
        let head = body[..<slashIndex].uppercased()
        let tail = body[slashIndex...]
        return "\(head)\(tail)"
      }
      return body.uppercased()
    }
    if uriString.hasPrefix("ph:") {
      return String(uriString.dropFirst("ph:".count))
    }
    return uriString
  }

  static func stableId(for localIdentifier: String) -> Int64 {
    var hash: UInt64 = 14695981039346656037
    let prime: UInt64 = 1099511628211
    for byte in localIdentifier.utf8 {
      hash ^= UInt64(byte)
      hash = hash &* prime
    }
    let positive = Int64(bitPattern: hash & 0x7FFF_FFFF_FFFF_FFFF)
    return positive == 0 ? 1 : positive
  }

  private func queryAllMedia() -> [[String: Any?]] {
    let authStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    guard authStatus == .authorized || authStatus == .limited else {
      return []
    }

    let albumMap = buildAlbumNameLookup()
    let options = PHFetchOptions()
    options.predicate = NSPredicate(
      format: "mediaType == %d || mediaType == %d",
      PHAssetMediaType.image.rawValue,
      PHAssetMediaType.video.rawValue
    )
    let fetched = PHAsset.fetchAssets(with: options)

    var items: [[String: Any?]] = []
    items.reserveCapacity(fetched.count)

    fetched.enumerateObjects { asset, _, _ in
      autoreleasepool {
        let resources = PHAssetResource.assetResources(for: asset)
        let isVideo = asset.mediaType == .video
        let primaryResource = resources.first(where: {
          isVideo
            ? ($0.type == .fullSizeVideo || $0.type == .video)
            : ($0.type == .fullSizePhoto || $0.type == .photo)
        }) ?? resources.first
        let displayName = primaryResource?.originalFilename ?? ""
        let primaryBytes = (primaryResource?.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0
        let isLivePhoto = asset.mediaSubtypes.contains(.photoLive)
        let pairedVideoBytes: Int64
        if isLivePhoto {
          let paired = resources.first(where: { $0.type == .fullSizePairedVideo || $0.type == .pairedVideo })
          pairedVideoBytes = (paired?.value(forKey: "fileSize") as? NSNumber)?.int64Value ?? 0
        } else {
          pairedVideoBytes = 0
        }
        let totalBytes = primaryBytes + pairedVideoBytes
        let mimeType: String
        if let uti = primaryResource?.uniformTypeIdentifier,
           let utType = UTType(uti),
           let preferredMime = utType.preferredMIMEType {
          mimeType = preferredMime
        } else {
          mimeType = isVideo ? "video/mp4" : "image/jpeg"
        }
        let dateAdded = Int64(asset.creationDate?.timeIntervalSince1970 ?? 0)
        let bucketName = albumMap[asset.localIdentifier] ?? "Camera Roll"

        items.append([
          "id": Self.stableId(for: asset.localIdentifier),
          "uri": "ph:\(asset.localIdentifier)",
          "type": isVideo ? "video" : "photo",
          "dateAdded": dateAdded,
          "size": totalBytes,
          "width": asset.pixelWidth,
          "height": asset.pixelHeight,
          "mimeType": mimeType,
          "displayName": displayName,
          "resolution": "\(asset.pixelWidth)x\(asset.pixelHeight)",
          "isLivePhoto": isLivePhoto,
          "livePhotoVideoUri": isLivePhoto ? "ph:\(asset.localIdentifier)" : nil,
          "livePhotoVideoId": nil,
          "path": nil,
          "bucketName": bucketName,
          "duration": isVideo ? Int64(asset.duration * 1000) : 0,
        ])
      }
    }

    items.shuffle()
    return items
  }

  private func buildAlbumNameLookup() -> [String: String] {
    var lookup: [String: String] = [:]
    let userAlbums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
    userAlbums.enumerateObjects { collection, _, _ in
      guard let title = collection.localizedTitle, !title.isEmpty else { return }
      let assets = PHAsset.fetchAssets(in: collection, options: nil)
      assets.enumerateObjects { asset, _, _ in
        if lookup[asset.localIdentifier] == nil {
          lookup[asset.localIdentifier] = title
        }
      }
    }

    let smartAlbums = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .any, options: nil)
    smartAlbums.enumerateObjects { collection, _, _ in
      if collection.assetCollectionSubtype == .smartAlbumAllHidden ||
         collection.assetCollectionSubtype == .smartAlbumUserLibrary ||
         collection.assetCollectionSubtype == .smartAlbumRecentlyAdded {
        return
      }
      guard let title = collection.localizedTitle, !title.isEmpty else { return }
      let assets = PHAsset.fetchAssets(in: collection, options: nil)
      assets.enumerateObjects { asset, _, _ in
        if lookup[asset.localIdentifier] == nil {
          lookup[asset.localIdentifier] = title
        }
      }
    }
    return lookup
  }

  private func loadExif(rawItem: [String: Any], result: @escaping FlutterResult) {
    guard let uriString = rawItem["uri"] as? String,
          (rawItem["type"] as? String) == "photo" else {
      result(rawItem)
      return
    }
    queue.async {
      let identifier = Self.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
        DispatchQueue.main.async { result(rawItem) }
        return
      }

      let options = PHImageRequestOptions()
      options.isNetworkAccessAllowed = true
      options.deliveryMode = .highQualityFormat
      self.imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
        var updated = rawItem
        if let data = data,
           let source = CGImageSourceCreateWithData(data as CFData, nil),
           let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] {
          let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
          let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]

          let make = (tiff?[kCGImagePropertyTIFFMake] as? String ?? "").trimmingCharacters(in: .whitespaces)
          let model = (tiff?[kCGImagePropertyTIFFModel] as? String ?? "").trimmingCharacters(in: .whitespaces)
          let camera: String
          if !make.isEmpty && !model.isEmpty {
            camera = model.lowercased().hasPrefix(make.lowercased()) ? model : "\(make) \(model)"
          } else if !model.isEmpty {
            camera = model
          } else if !make.isEmpty {
            camera = make
          } else {
            camera = "--"
          }

          let isoList = exif?[kCGImagePropertyExifISOSpeedRatings] as? [NSNumber]
          let iso = isoList?.first?.stringValue ?? "--"

          let exposure = (exif?[kCGImagePropertyExifExposureTime] as? NSNumber)?.doubleValue
          let shutter = exposure.map { Self.formatShutterSpeed($0) } ?? "--"

          let focal = (exif?[kCGImagePropertyExifFocalLength] as? NSNumber)?.doubleValue
          let focalLength = focal.map { "\(Int($0.rounded()))mm" } ?? "--"

          let fNumber = (exif?[kCGImagePropertyExifFNumber] as? NSNumber)?.doubleValue
          let aperture = fNumber.map { Self.formatAperture($0) } ?? "--"

          updated["camera"] = camera
          updated["iso"] = iso
          updated["shutter"] = shutter
          updated["focalLength"] = focalLength
          updated["aperture"] = aperture
        }

        DispatchQueue.main.async {
          result(updated)
        }
      }
    }
  }

  private func loadThumbnail(
    uriString: String,
    width: Int,
    height: Int,
    result: @escaping FlutterResult
  ) {
    queue.async {
      let identifier = Self.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
        DispatchQueue.main.async { result(nil) }
        return
      }

      let options = PHImageRequestOptions()
      options.deliveryMode = .highQualityFormat
      options.resizeMode = .fast
      options.isNetworkAccessAllowed = true

      var didReply = false
      let replyLock = NSLock()
      let targetSize = CGSize(width: width, height: height)
      self.imageManager.requestImage(
        for: asset,
        targetSize: targetSize,
        contentMode: .aspectFit,
        options: options
      ) { image, info in
        let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
        if isDegraded {
          return
        }
        self.queue.async {
          let data = image?.jpegData(compressionQuality: 0.85)
          replyLock.lock()
          let shouldSend = !didReply
          didReply = true
          replyLock.unlock()
          guard shouldSend else { return }
          DispatchQueue.main.async {
            result(data.map { FlutterStandardTypedData(bytes: $0) })
          }
        }
      }
    }
  }

  private func loadVideoDurationMs(uriString: String, result: @escaping FlutterResult) {
    queue.async {
      let identifier = Self.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
        DispatchQueue.main.async { result(nil) }
        return
      }
      let durationMs = Int64(asset.duration * 1000)
      DispatchQueue.main.async { result(durationMs) }
    }
  }

  private func moveMedia(
    items: [[String: Any]],
    destinationFolder: String,
    result: @escaping FlutterResult
  ) {
    let albumTitle = (destinationFolder.split(separator: "/").last.map(String.init) ?? destinationFolder)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    if albumTitle.isEmpty {
      result(FlutterError(code: "invalid_args", message: "目标相册名称不能为空", details: nil))
      return
    }

    queue.async {
      let identifiers = items.compactMap { $0["uri"] as? String }.map(Self.localIdentifier(from:))
      let assets = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
      if assets.count == 0 {
        DispatchQueue.main.async { result(true) }
        return
      }

      self.albumMutationLock.lock()
      let existingAlbum = self.findAlbum(named: albumTitle)
      PHPhotoLibrary.shared().performChanges({
        if let album = existingAlbum {
          PHAssetCollectionChangeRequest(for: album)?.addAssets(assets)
        } else {
          let createRequest = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: albumTitle)
          createRequest.addAssets(assets)
        }
      }) { success, error in
        self.albumMutationLock.unlock()
        DispatchQueue.main.async {
          if let error = error, !success {
            result(FlutterError(code: "move_failed", message: error.localizedDescription, details: nil))
          } else {
            result(success)
          }
        }
      }
    }
  }

  private func deleteMedia(uriStrings: [String], result: @escaping FlutterResult) {
    queue.async {
      let identifiers = uriStrings.map(Self.localIdentifier(from:))
      let assets = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
      if assets.count == 0 {
        DispatchQueue.main.async { result(true) }
        return
      }

      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.deleteAssets(assets)
      }) { success, error in
        DispatchQueue.main.async {
          if let error = error, !success {
            let nsError = error as NSError
            if nsError.domain == PHPhotosErrorDomain && nsError.code == PHPhotosError.userCancelled.rawValue {
              result(false)
            } else {
              result(FlutterError(code: "delete_failed", message: error.localizedDescription, details: nil))
            }
          } else {
            result(success)
          }
        }
      }
    }
  }

  private func shareMedia(uriString: String, result: @escaping FlutterResult) {
    queue.async {
      let identifier = Self.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
        DispatchQueue.main.async {
          result(FlutterError(code: "not_found", message: "未找到待分享媒体", details: nil))
        }
        return
      }

      let resources = PHAssetResource.assetResources(for: asset)
      if asset.mediaType == .video {
        let options = PHVideoRequestOptions()
        options.isNetworkAccessAllowed = true
        self.imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
          if let url = (avAsset as? AVURLAsset)?.url {
            DispatchQueue.main.async {
              self.presentShareSheet(items: [url], result: result)
            }
            return
          }
          self.exportResourceToShareTemp(asset: asset, resources: resources, isVideo: true, result: result)
        }
        return
      }

      self.exportResourceToShareTemp(asset: asset, resources: resources, isVideo: false, result: result)
    }
  }

  private func exportResourceToShareTemp(
    asset: PHAsset,
    resources: [PHAssetResource],
    isVideo: Bool,
    result: @escaping FlutterResult
  ) {
    let targetResource = resources.first(where: {
      isVideo
        ? ($0.type == .fullSizeVideo || $0.type == .video)
        : ($0.type == .fullSizePhoto || $0.type == .photo)
    }) ?? resources.first

    guard let resource = targetResource else {
      DispatchQueue.main.async { result(nil) }
      return
    }

    let shareDir = FileManager.default.temporaryDirectory.appendingPathComponent("share_media", isDirectory: true)
    try? FileManager.default.createDirectory(at: shareDir, withIntermediateDirectories: true)
    Self.trimCacheDirectory(shareDir, maxBytes: 80 * 1024 * 1024)

    let fallbackExt = isVideo ? "mp4" : "jpg"
    let rawName = resource.originalFilename.isEmpty ? "relive_\(UUID().uuidString).\(fallbackExt)" : resource.originalFilename
    let fileUrl = shareDir.appendingPathComponent("\(UUID().uuidString)_\(rawName)")

    let options = PHAssetResourceRequestOptions()
    options.isNetworkAccessAllowed = true
    PHAssetResourceManager.default().writeData(for: resource, toFile: fileUrl, options: options) { error in
      DispatchQueue.main.async {
        if error == nil && FileManager.default.fileExists(atPath: fileUrl.path) {
          self.presentShareSheet(items: [fileUrl], result: result)
        } else {
          try? FileManager.default.removeItem(at: fileUrl)
          result(nil)
        }
      }
    }
  }

  private func presentShareSheet(items: [Any], result: @escaping FlutterResult) {
    guard !items.isEmpty,
          let topController = Self.activeViewController() else {
      result(nil)
      return
    }
    let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
    if let popover = controller.popoverPresentationController {
      popover.sourceView = topController.view
      popover.sourceRect = CGRect(
        x: topController.view.bounds.midX,
        y: topController.view.bounds.midY,
        width: 1,
        height: 1
      )
      popover.permittedArrowDirections = []
    }
    topController.present(controller, animated: true)
    result(nil)
  }

  private func extractLivePhotoVideo(uriString: String, result: @escaping FlutterResult) {
    queue.async {
      let identifier = Self.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject,
            asset.mediaSubtypes.contains(.photoLive) else {
        DispatchQueue.main.async { result(nil) }
        return
      }

      let resources = PHAssetResource.assetResources(for: asset)
      guard let videoResource = resources.first(where: { $0.type == .fullSizePairedVideo })
        ?? resources.first(where: { $0.type == .pairedVideo }) else {
        DispatchQueue.main.async { result(nil) }
        return
      }

      self.writeResourceAtomically(
        resource: videoResource,
        subdir: "live_videos",
        stableKey: "\(Self.stableId(for: identifier))",
        defaultExtension: "mov",
        result: result
      )
    }
  }

  private func resolvePlayableVideoUri(uriString: String, result: @escaping FlutterResult) {
    if !uriString.hasPrefix("ph:") {
      result(uriString)
      return
    }

    queue.async {
      let identifier = Self.localIdentifier(from: uriString)
      guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
        DispatchQueue.main.async { result(nil) }
        return
      }

      if asset.mediaSubtypes.contains(.photoLive) {
        self.extractLivePhotoVideo(uriString: uriString, result: result)
        return
      }

      let options = PHVideoRequestOptions()
      options.isNetworkAccessAllowed = true
      options.deliveryMode = .highQualityFormat
      self.imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
        if let urlAsset = avAsset as? AVURLAsset {
          DispatchQueue.main.async {
            result(urlAsset.url.absoluteString)
          }
          return
        }

        let resources = PHAssetResource.assetResources(for: asset)
        guard let videoResource = resources.first(where: { $0.type == .fullSizeVideo })
          ?? resources.first(where: { $0.type == .video }) else {
          DispatchQueue.main.async { result(nil) }
          return
        }

        let ext = URL(fileURLWithPath: videoResource.originalFilename).pathExtension
        self.writeResourceAtomically(
          resource: videoResource,
          subdir: "feed_videos",
          stableKey: "\(Self.stableId(for: identifier))",
          defaultExtension: ext.isEmpty ? "mov" : ext,
          result: result
        )
      }
    }
  }

  private func writeResourceAtomically(
    resource: PHAssetResource,
    subdir: String,
    stableKey: String,
    defaultExtension: String,
    result: @escaping FlutterResult
  ) {
    let cacheDir = FileManager.default.temporaryDirectory.appendingPathComponent(subdir, isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
    } catch {
      DispatchQueue.main.async { result(nil) }
      return
    }

    Self.trimCacheDirectory(cacheDir, maxBytes: 150 * 1024 * 1024)
    let targetUrl = cacheDir.appendingPathComponent("\(stableKey).\(defaultExtension)")
    if FileManager.default.fileExists(atPath: targetUrl.path) {
      DispatchQueue.main.async { result(targetUrl.absoluteString) }
      return
    }

    let tempUrl = cacheDir.appendingPathComponent("\(stableKey)_\(UUID().uuidString).tmp")
    let options = PHAssetResourceRequestOptions()
    options.isNetworkAccessAllowed = true
    PHAssetResourceManager.default().writeData(for: resource, toFile: tempUrl, options: options) { error in
      self.queue.async {
        if error == nil && FileManager.default.fileExists(atPath: tempUrl.path) {
          if !FileManager.default.fileExists(atPath: targetUrl.path) {
            try? FileManager.default.moveItem(at: tempUrl, to: targetUrl)
          } else {
            try? FileManager.default.removeItem(at: tempUrl)
          }
          let finalExists = FileManager.default.fileExists(atPath: targetUrl.path)
          DispatchQueue.main.async {
            result(finalExists ? targetUrl.absoluteString : nil)
          }
        } else {
          try? FileManager.default.removeItem(at: tempUrl)
          DispatchQueue.main.async { result(nil) }
        }
      }
    }
  }

  private static func trimCacheDirectory(_ dir: URL, maxBytes: Int64) {
    guard let files = try? FileManager.default.contentsOfDirectory(
      at: dir,
      includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
      options: [.skipsHiddenFiles]
    ) else { return }

    var entries: [(url: URL, size: Int64, date: Date)] = []
    var totalSize: Int64 = 0
    for url in files {
      let values = try? url.resourceValues(forKeys: [.fileSizeKey, .contentModificationDateKey])
      let size = Int64(values?.fileSize ?? 0)
      let date = values?.contentModificationDate ?? Date.distantPast
      totalSize += size
      entries.append((url, size, date))
    }

    if totalSize <= maxBytes { return }
    entries.sort { $0.date < $1.date }
    for entry in entries {
      if totalSize <= maxBytes { break }
      if (try? FileManager.default.removeItem(at: entry.url)) != nil {
        totalSize -= entry.size
      }
    }
  }

  private func findAlbum(named title: String) -> PHAssetCollection? {
    let options = PHFetchOptions()
    options.predicate = NSPredicate(format: "title == %@", title)
    return PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: options).firstObject
  }

  private static func formatAperture(_ value: Double) -> String {
    if value.truncatingRemainder(dividingBy: 1.0) == 0.0 {
      return "f/\(Int(value))"
    }
    return String(format: "f/%.1f", value)
  }

  private static func formatShutterSpeed(_ value: Double) -> String {
    if value < 1.0 && value > 0 {
      return "1/\(Int((1.0 / value).rounded()))s"
    }
    if value.truncatingRemainder(dividingBy: 1.0) == 0.0 {
      return "\(Int(value))s"
    }
    return "\(value)s"
  }

  private static func activeViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let keyWindow = scenes.flatMap { $0.windows }.first(where: { $0.isKeyWindow })
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
