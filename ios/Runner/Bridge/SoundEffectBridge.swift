import AVFoundation
import Flutter
import Foundation

/// iOS 轻量交互音效播放器桥接器，复用混音会话低延迟播放内置音频资产。
final class SoundEffectBridge: NSObject {
  static let channelName = "com.jian.relive/sound_effects"

  private var players: [String: AVAudioPlayer] = [:]

  func configure() {
    do {
      try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      NSLog("SoundEffectBridge: 配置音频会话失败: \(error.localizedDescription)")
    }

    preload(key: "card_swipe", assetPath: "assets/sounds/cards.mp3")
    preload(key: "delete", assetPath: "assets/sounds/delete_sound.mp3")
    preload(key: "like", assetPath: "assets/sounds/magic.mp3")
    preload(key: "start", assetPath: "assets/sounds/start.mp3")
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "play":
      guard let args = call.arguments as? [String: Any],
            let effectKey = args["effect"] as? String else {
        result(nil)
        return
      }
      if let player = players[effectKey] {
        player.currentTime = 0
        player.play()
      }
      result(nil)
    case "release":
      players.values.forEach { $0.stop() }
      players.removeAll()
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func preload(key: String, assetPath: String) {
    let lookupKey = FlutterDartProject.lookupKey(forAsset: assetPath)
    guard let filePath = Bundle.main.path(forResource: lookupKey, ofType: nil) else {
      return
    }
    let fileUrl = URL(fileURLWithPath: filePath)
    do {
      let player = try AVAudioPlayer(contentsOf: fileUrl)
      player.prepareToPlay()
      players[key] = player
    } catch {
      NSLog("SoundEffectBridge: 预加载音效失败 \(key): \(error.localizedDescription)")
    }
  }
}
