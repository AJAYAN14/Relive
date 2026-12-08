import AVFoundation
import Flutter
import ImageIO
import Photos
import UIKit

/// iOS 媒体库查询、缩略图按需解码、EXIF 读取、系统删除确认与分享桥接器。
final class MediaLibraryBridge: NSObject {
  static let channelName = "com.jian.relive/media_library"

  private let queue = DispatchQueue(label: "com.jian.relive.media_library", qos: .userInitiated)
  private let imageManager = PHCachingImageManager()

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
      let resources = PHAssetResource.assetResources(for: asset)
      let primaryResource = resources.first
      let displayName = primaryResource?.originalFilename ?? ""
      let totalBytes = resources.reduce(Int64(0)) { partial, resource in
        let fileSize = resource.value(forKey: "fileSize") as? Int64 ?? 0
        return partial + fileSize
      }
      let mimeType = primaryResource?.uniformTypeIdentifier ?? (
        asset.mediaType == .video ? "video/mp4" : "image/jpeg"
      )
      let isVideo = asset.mediaType == .video
      let isLivePhoto = asset.mediaSubtypes.contains(.photoLive)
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

    items.shuffle()
    return items
  }

  private func buildAlbumNameLookup() -> [String: String] {
    var lookup: [String: String] = [:]
    let albums = PHAssetCollection.fetchAssetCollections(with: .album, subtype: .any, options: nil)
    albums.enumerateObjects { collection, _, _ in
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
    let identifier = Self.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(rawItem)
      return
    }

    let options = PHContentEditingInputRequestOptions()
    options.isNetworkAccessAllowed = true
    asset.requestContentEditingInput(with: options) { input, _ in
      var updated = rawItem
      if let url = input?.fullSizeImageURL,
         let source = CGImageSourceCreateWithURL(url as CFURL, nil),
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
        let focalLength = focal.map { "\(Int($0))mm" } ?? "--"

        let fNumber = (exif?[kCGImagePropertyExifFNumber] as? NSNumber)?.doubleValue
        let aperture = fNumber.map { "f/\($0)" } ?? "--"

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

  private func loadThumbnail(
    uriString: String,
    width: Int,
    height: Int,
    result: @escaping FlutterResult
  ) {
    let identifier = Self.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(nil)
      return
    }

    let options = PHImageRequestOptions()
    options.deliveryMode = .highQualityFormat
    options.resizeMode = .fast
    options.isNetworkAccessAllowed = true

    var didReply = false
    let targetSize = CGSize(width: width, height: height)
    imageManager.requestImage(
      for: asset,
      targetSize: targetSize,
      contentMode: .aspectFit,
      options: options
    ) { image, info in
      let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
      if isDegraded && image == nil {
        return
      }
      let data = image?.jpegData(compressionQuality: 0.85)
      DispatchQueue.main.async {
        if didReply {
          return
        }
        didReply = true
        result(data.map { FlutterStandardTypedData(bytes: $0) })
      }
    }
  }

  private func loadVideoDurationMs(uriString: String, result: @escaping FlutterResult) {
    let identifier = Self.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(nil)
      return
    }
    result(Int64(asset.duration * 1000))
  }

  private func moveMedia(
    items: [[String: Any]],
    destinationFolder: String,
    result: @escaping FlutterResult
  ) {
    let identifiers = items.compactMap { $0["uri"] as? String }.map(Self.localIdentifier(from:))
    let assets = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
    if assets.count == 0 {
      result(true)
      return
    }

    let albumTitle = destinationFolder.split(separator: "/").last.map(String.init) ?? destinationFolder
    let existingAlbum = findAlbum(named: albumTitle)

    PHPhotoLibrary.shared().performChanges({
      if let album = existingAlbum {
        PHAssetCollectionChangeRequest(for: album)?.addAssets(assets)
      } else {
        let createRequest = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: albumTitle)
        createRequest.addAssets(assets)
      }
    }) { success, error in
      DispatchQueue.main.async {
        if let error = error, !success {
          result(FlutterError(code: "move_failed", message: error.localizedDescription, details: nil))
        } else {
          result(success)
        }
      }
    }
  }

  private func deleteMedia(uriStrings: [String], result: @escaping FlutterResult) {
    let identifiers = uriStrings.map(Self.localIdentifier(from:))
    let assets = PHAsset.fetchAssets(withLocalIdentifiers: identifiers, options: nil)
    if assets.count == 0 {
      result(true)
      return
    }

    PHPhotoLibrary.shared().performChanges({
      PHAssetChangeRequest.deleteAssets(assets)
    }) { success, error in
      DispatchQueue.main.async {
        if let error = error, !success {
          let nsError = error as NSError
          if nsError.code == PHPhotosError.userCancelled.rawValue {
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

  private func shareMedia(uriString: String, result: @escaping FlutterResult) {
    let identifier = Self.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(FlutterError(code: "not_found", message: "未找到待分享媒体", details: nil))
      return
    }

    if asset.mediaType == .video {
      let options = PHVideoRequestOptions()
      options.isNetworkAccessAllowed = true
      imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
        let url = (avAsset as? AVURLAsset)?.url
        DispatchQueue.main.async {
          self.presentShareSheet(items: url.map { [$0] } ?? [], result: result)
        }
      }
      return
    }

    let options = PHImageRequestOptions()
    options.isNetworkAccessAllowed = true
    imageManager.requestImageDataAndOrientation(for: asset, options: options) { data, _, _, _ in
      DispatchQueue.main.async {
        self.presentShareSheet(items: data.map { [$0] } ?? [], result: result)
      }
    }
  }

  private func presentShareSheet(items: [Any], result: @escaping FlutterResult) {
    guard !items.isEmpty,
          let rootController = Self.activeViewController() else {
      result(nil)
      return
    }
    let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
    rootController.present(controller, animated: true)
    result(nil)
  }

  private func extractLivePhotoVideo(uriString: String, result: @escaping FlutterResult) {
    let identifier = Self.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject,
          asset.mediaSubtypes.contains(.photoLive) else {
      result(nil)
      return
    }

    let resources = PHAssetResource.assetResources(for: asset)
    guard let videoResource = resources.first(where: { $0.type == .pairedVideo }) else {
      result(nil)
      return
    }

    let cacheDir = FileManager.default.temporaryDirectory.appendingPathComponent("live_videos", isDirectory: true)
    do {
      try FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
    } catch {
      result(nil)
      return
    }

    let targetUrl = cacheDir.appendingPathComponent("\(Self.stableId(for: identifier)).mov")
    if FileManager.default.fileExists(atPath: targetUrl.path) {
      result(targetUrl.absoluteString)
      return
    }

    let options = PHAssetResourceRequestOptions()
    options.isNetworkAccessAllowed = true
    PHAssetResourceManager.default().writeData(for: videoResource, toFile: targetUrl, options: options) { error in
      DispatchQueue.main.async {
        result(error == nil ? targetUrl.absoluteString : nil)
      }
    }
  }

  private func resolvePlayableVideoUri(uriString: String, result: @escaping FlutterResult) {
    if !uriString.hasPrefix("ph:") {
      result(uriString)
      return
    }

    let identifier = Self.localIdentifier(from: uriString)
    guard let asset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: nil).firstObject else {
      result(nil)
      return
    }

    if asset.mediaSubtypes.contains(.photoLive) {
      extractLivePhotoVideo(uriString: uriString, result: result)
      return
    }

    let options = PHVideoRequestOptions()
    options.isNetworkAccessAllowed = true
    options.deliveryMode = .highQualityFormat
    imageManager.requestAVAsset(forVideo: asset, options: options) { avAsset, _, _ in
      if let urlAsset = avAsset as? AVURLAsset {
        DispatchQueue.main.async {
          result(urlAsset.url.absoluteString)
        }
        return
      }

      let resources = PHAssetResource.assetResources(for: asset)
      guard let videoResource = resources.first(where: { $0.type == .video || $0.type == .fullSizeVideo }) else {
        DispatchQueue.main.async { result(nil) }
        return
      }

      let cacheDir = FileManager.default.temporaryDirectory.appendingPathComponent("feed_videos", isDirectory: true)
      do {
        try FileManager.default.createDirectory(at: cacheDir, withIntermediateDirectories: true)
      } catch {
        DispatchQueue.main.async { result(nil) }
        return
      }

      let targetUrl = cacheDir.appendingPathComponent("\(Self.stableId(for: identifier)).mp4")
      if FileManager.default.fileExists(atPath: targetUrl.path) {
        DispatchQueue.main.async { result(targetUrl.absoluteString) }
        return
      }

      let resourceOptions = PHAssetResourceRequestOptions()
      resourceOptions.isNetworkAccessAllowed = true
      PHAssetResourceManager.default().writeData(for: videoResource, toFile: targetUrl, options: resourceOptions) { error in
        DispatchQueue.main.async {
          result(error == nil ? targetUrl.absoluteString : nil)
        }
      }
    }
  }

  private func findAlbum(named title: String) -> PHAssetCollection? {
    let options = PHFetchOptions()
    options.predicate = NSPredicate(format: "title == %@", title)
    return PHAssetCollection.fetchAssetCollections(with: .album, subtype: .albumRegular, options: options).firstObject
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
    return keyWindow?.rootViewController
  }
}
