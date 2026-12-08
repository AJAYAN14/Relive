import AVFoundation
import Flutter
import Foundation

/// iOS 轻量交互音效播放器桥接器，复用混音会话低延迟播放内置音频资产。
final class SoundEffectBridge: NSObject {
  static let channelName = "com.jian.relive/sound_effects"

  private var playerPools: [String: [AVAudioPlayer]] = [:]
  private var isAudioSessionConfigured = false
  private var isPreloaded = false

  func configure() {
    if !isAudioSessionConfigured {
      do {
        try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        isAudioSessionConfigured = true
      } catch {
        NSLog("SoundEffectBridge: 配置音频会话失败: \(error.localizedDescription)")
      }
    }

    if !isPreloaded {
      preload(key: "card_swipe", assetPath: "assets/sounds/cards.mp3", copies: 3)
      preload(key: "delete", assetPath: "assets/sounds/delete_sound.mp3", copies: 2)
      preload(key: "like", assetPath: "assets/sounds/magic.mp3", copies: 2)
      preload(key: "start", assetPath: "assets/sounds/start.mp3", copies: 1)
      isPreloaded = true
    }
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "play":
      guard let args = call.arguments as? [String: Any],
            let effectKey = args["effect"] as? String else {
        result(nil)
        return
      }
      if !isPreloaded {
        configure()
      }
      if isAudioSessionConfigured {
        try? AVAudioSession.sharedInstance().setActive(true)
      }
      if let pool = playerPools[effectKey], !pool.isEmpty {
        let player = pool.first(where: { !$0.isPlaying }) ?? pool[0]
        player.currentTime = 0
        player.play()
      }
      result(nil)
    case "release":
      playerPools.values.flatMap { $0 }.forEach { $0.stop() }
      playerPools.removeAll()
      isPreloaded = false
      if isAudioSessionConfigured {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func preload(key: String, assetPath: String, copies: Int) {
    let lookupKey = FlutterDartProject.lookupKey(forAsset: assetPath)
    guard let filePath = Bundle.main.path(forResource: lookupKey, ofType: nil) else {
      return
    }
    let fileUrl = URL(fileURLWithPath: filePath)
    var list: [AVAudioPlayer] = []
    for _ in 0..<copies {
      if let player = try? AVAudioPlayer(contentsOf: fileUrl) {
        player.prepareToPlay()
        list.append(player)
      }
    }
    if !list.isEmpty {
      playerPools[key] = list
    }
  }
}
