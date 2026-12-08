import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let permissionsBridge = PermissionsBridge()
  private let mediaLibraryBridge = MediaLibraryBridge()
  private let mediaAnalysisBridge = MediaAnalysisBridge()
  private let mediaProcessingBridge = MediaProcessingBridge()
  private let soundEffectBridge = SoundEffectBridge()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()

    FlutterMethodChannel(name: PermissionsBridge.channelName, binaryMessenger: messenger)
      .setMethodCallHandler(permissionsBridge.handle)

    FlutterMethodChannel(name: MediaLibraryBridge.channelName, binaryMessenger: messenger)
      .setMethodCallHandler(mediaLibraryBridge.handle)
    FlutterEventChannel(name: MediaLibraryBridge.motionEventChannelName, binaryMessenger: messenger)
      .setStreamHandler(mediaLibraryBridge)

    FlutterMethodChannel(name: MediaAnalysisBridge.methodChannelName, binaryMessenger: messenger)
      .setMethodCallHandler(mediaAnalysisBridge.handle)
    FlutterEventChannel(name: MediaAnalysisBridge.eventChannelName, binaryMessenger: messenger)
      .setStreamHandler(mediaAnalysisBridge)

    FlutterMethodChannel(name: MediaProcessingBridge.methodChannelName, binaryMessenger: messenger)
      .setMethodCallHandler(mediaProcessingBridge.handle)
    FlutterEventChannel(name: MediaProcessingBridge.eventChannelName, binaryMessenger: messenger)
      .setStreamHandler(mediaProcessingBridge)

    soundEffectBridge.configure()
    FlutterMethodChannel(name: SoundEffectBridge.channelName, binaryMessenger: messenger)
      .setMethodCallHandler(soundEffectBridge.handle)
  }
}
