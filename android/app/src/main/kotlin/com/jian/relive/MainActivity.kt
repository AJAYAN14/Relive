package com.jian.relive

import android.content.Intent
import com.jian.relive.bridge.MediaAnalysisBridge
import com.jian.relive.bridge.MediaLibraryBridge
import com.jian.relive.bridge.MediaProcessingBridge
import com.jian.relive.bridge.PermissionsBridge
import com.jian.relive.bridge.SoundEffectBridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Flutter 宿主主活动，负责绑定全量双端原生桥接通道并转发系统回调结果。
 */
class MainActivity : FlutterActivity() {

    private var permissionsBridge: PermissionsBridge? = null
    private var mediaLibraryBridge: MediaLibraryBridge? = null
    private var mediaAnalysisBridge: MediaAnalysisBridge? = null
    private var mediaProcessingBridge: MediaProcessingBridge? = null
    private var soundEffectBridge: SoundEffectBridge? = null

    private var permissionsChannel: MethodChannel? = null
    private var mediaLibraryChannel: MethodChannel? = null
    private var mediaLibraryMotionChannel: EventChannel? = null
    private var mediaAnalysisChannel: MethodChannel? = null
    private var mediaAnalysisEventChannel: EventChannel? = null
    private var mediaProcessingChannel: MethodChannel? = null
    private var mediaProcessingEventChannel: EventChannel? = null
    private var soundEffectChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        permissionsBridge = PermissionsBridge(this).also { bridge ->
            permissionsChannel = MethodChannel(messenger, PermissionsBridge.CHANNEL_NAME).apply {
                setMethodCallHandler(bridge)
            }
        }
        mediaLibraryBridge = MediaLibraryBridge(this).also { bridge ->
            mediaLibraryChannel = MethodChannel(messenger, MediaLibraryBridge.CHANNEL_NAME).apply {
                setMethodCallHandler(bridge)
            }
            mediaLibraryMotionChannel = EventChannel(messenger, MediaLibraryBridge.MOTION_EVENT_CHANNEL_NAME).apply {
                setStreamHandler(bridge)
            }
        }
        mediaAnalysisBridge = MediaAnalysisBridge(applicationContext).also { bridge ->
            mediaAnalysisChannel = MethodChannel(messenger, MediaAnalysisBridge.METHOD_CHANNEL_NAME).apply {
                setMethodCallHandler(bridge)
            }
            mediaAnalysisEventChannel = EventChannel(messenger, MediaAnalysisBridge.EVENT_CHANNEL_NAME).apply {
                setStreamHandler(bridge)
            }
        }
        mediaProcessingBridge = MediaProcessingBridge(applicationContext).also { bridge ->
            mediaProcessingChannel = MethodChannel(messenger, MediaProcessingBridge.METHOD_CHANNEL_NAME).apply {
                setMethodCallHandler(bridge)
            }
            mediaProcessingEventChannel = EventChannel(messenger, MediaProcessingBridge.EVENT_CHANNEL_NAME).apply {
                setStreamHandler(bridge)
            }
        }
        soundEffectBridge = SoundEffectBridge(applicationContext).also { bridge ->
            soundEffectChannel = MethodChannel(messenger, SoundEffectBridge.CHANNEL_NAME).apply {
                setMethodCallHandler(bridge)
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        if (permissionsBridge?.handleRequestPermissionsResult(requestCode) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (permissionsBridge?.handleActivityResult(requestCode) == true) {
            return
        }
        if (mediaLibraryBridge?.handleActivityResult(requestCode, resultCode) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        permissionsChannel?.setMethodCallHandler(null)
        mediaLibraryChannel?.setMethodCallHandler(null)
        mediaLibraryMotionChannel?.setStreamHandler(null)
        mediaAnalysisChannel?.setMethodCallHandler(null)
        mediaAnalysisEventChannel?.setStreamHandler(null)
        mediaProcessingChannel?.setMethodCallHandler(null)
        mediaProcessingEventChannel?.setStreamHandler(null)
        soundEffectChannel?.setMethodCallHandler(null)

        permissionsBridge?.dispose()
        mediaLibraryBridge?.dispose()
        mediaAnalysisBridge?.dispose()
        mediaProcessingBridge?.dispose()
        soundEffectBridge?.dispose()
        super.onDestroy()
    }
}
