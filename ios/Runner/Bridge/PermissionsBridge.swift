import Flutter
import Photos
import PhotosUI
import UIKit

/// iOS 16+ 现代相册权限检查、授权与受限图库选择器桥接处理器。
final class PermissionsBridge: NSObject {
  static let channelName = "com.jian.relive/permissions"

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "checkPermissions":
      result(buildSnapshot())
    case "requestMediaPermissions":
      PHPhotoLibrary.requestAuthorization(for: .readWrite) { _ in
        DispatchQueue.main.async {
          result(self.buildSnapshot())
        }
      }
    case "requestManageStorage":
      result(true)
    case "presentLimitedLibraryPicker":
      DispatchQueue.main.async {
        guard PHPhotoLibrary.authorizationStatus(for: .readWrite) == .limited else {
          result(nil)
          return
        }
        guard let topController = self.activeViewController() else {
          result(FlutterError(code: "no_view_controller", message: "未找到可用视图控制器", details: nil))
          return
        }
        PHPhotoLibrary.shared().presentLimitedLibraryPicker(from: topController) { _ in
          DispatchQueue.main.async {
            result(nil)
          }
        }
      }
    case "openUrl":
      guard
        let args = call.arguments as? [String: Any],
        let urlString = args["url"] as? String,
        let url = URL(string: urlString)
      else {
        result(FlutterError(code: "invalid_args", message: "无效的 url 参数", details: nil))
        return
      }
      DispatchQueue.main.async {
        UIApplication.shared.open(url, options: [:]) { success in
          result(success)
        }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func buildSnapshot() -> [String: Bool] {
    let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    let hasFullAccess = status == .authorized
    let hasLimitedAccess = status == .limited
    return [
      "hasFullAccess": hasFullAccess,
      "hasLimitedAccess": hasLimitedAccess,
      "hasManageStorage": true,
    ]
  }

  private func activeViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let keyWindow = scenes.flatMap { $0.windows }.first(where: { $0.isKeyWindow })
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
