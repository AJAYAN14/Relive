package com.jian.relive.bridge

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Android 轻量交互音效池桥接器，预加载并低延迟播放 Flutter 内置音频资产。
 */
class SoundEffectBridge(
    private val context: Context
) : MethodChannel.MethodCallHandler {

    private val soundPool: SoundPool
    private val loadedIds = mutableSetOf<Int>()
    private val effectSoundIds = mutableMapOf<String, Int>()
    private var pendingSoundId: Int? = null

    init {
        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(attributes)
            .build()

        soundPool.setOnLoadCompleteListener { pool, sampleId, status ->
            if (status == 0) {
                loadedIds.add(sampleId)
                if (pendingSoundId == sampleId) {
                    pendingSoundId = null
                    pool.play(sampleId, 1f, 1f, 1, 0, 1f)
                }
            }
        }

        preloadEffect("card_swipe", "assets/sounds/cards.mp3")
        preloadEffect("delete", "assets/sounds/delete_sound.mp3")
        preloadEffect("like", "assets/sounds/magic.mp3")
        preloadEffect("start", "assets/sounds/start.mp3")
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "play" -> {
                val effectKey = call.argument<String>("effect").orEmpty()
                playEffect(effectKey)
                result.success(null)
            }
            "release" -> {
                dispose()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun dispose() {
        loadedIds.clear()
        effectSoundIds.clear()
        pendingSoundId = null
        soundPool.release()
    }

    private fun preloadEffect(effectKey: String, assetPath: String) {
        runCatching {
            val lookupKey = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(assetPath)
            context.assets.openFd(lookupKey).use { fd ->
                val soundId = soundPool.load(fd, 1)
                effectSoundIds[effectKey] = soundId
            }
        }.onFailure { error ->
            Log.w(TAG, "预加载音效失败: $effectKey", error)
        }
    }

    private fun playEffect(effectKey: String) {
        val soundId = effectSoundIds[effectKey] ?: return
        if (loadedIds.contains(soundId)) {
            soundPool.play(soundId, 1f, 1f, 1, 0, 1f)
        } else {
            pendingSoundId = soundId
        }
    }

    companion object {
        const val CHANNEL_NAME = "com.jian.relive/sound_effects"
        private const val TAG = "SoundEffectBridge"
    }
}
