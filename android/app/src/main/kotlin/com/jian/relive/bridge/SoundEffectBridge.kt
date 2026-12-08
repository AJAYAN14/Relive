package com.jian.relive.bridge

import android.content.Context
import android.media.AudioAttributes
import android.media.SoundPool
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ConcurrentHashMap

/**
 * Android 轻量交互音效池桥接器，预加载并低延迟播放 Flutter 内置音频资产。
 */
class SoundEffectBridge(
    private val context: Context
) : MethodChannel.MethodCallHandler {

    private var soundPool: SoundPool? = null
    private val loadedIds = ConcurrentHashMap.newKeySet<Int>()
    private val effectSoundIds = ConcurrentHashMap<String, Int>()
    private val pendingSoundIds = ConcurrentHashMap.newKeySet<Int>()
    private val poolLock = Any()

    init {
        ensurePoolInitialized()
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
        synchronized(poolLock) {
            loadedIds.clear()
            effectSoundIds.clear()
            pendingSoundIds.clear()
            soundPool?.release()
            soundPool = null
        }
    }

    private fun ensurePoolInitialized(): SoundPool {
        synchronized(poolLock) {
            soundPool?.let { return it }
            val attributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val pool = SoundPool.Builder()
                .setMaxStreams(4)
                .setAudioAttributes(attributes)
                .build()

            pool.setOnLoadCompleteListener { activePool, sampleId, status ->
                if (status == 0) {
                    loadedIds.add(sampleId)
                    if (pendingSoundIds.remove(sampleId)) {
                        activePool.play(sampleId, 1f, 1f, 1, 0, 1f)
                    }
                } else {
                    pendingSoundIds.remove(sampleId)
                }
            }
            soundPool = pool
            preloadEffect(pool, "card_swipe", "assets/sounds/cards.mp3")
            preloadEffect(pool, "delete", "assets/sounds/delete_sound.mp3")
            preloadEffect(pool, "like", "assets/sounds/magic.mp3")
            preloadEffect(pool, "start", "assets/sounds/start.mp3")
            return pool
        }
    }

    private fun preloadEffect(pool: SoundPool, effectKey: String, assetPath: String) {
        runCatching {
            val lookupKey = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(assetPath)
            context.assets.openFd(lookupKey).use { fd ->
                val soundId = pool.load(fd, 1)
                effectSoundIds[effectKey] = soundId
            }
        }.onFailure { error ->
            Log.w(TAG, "预加载音效失败: $effectKey", error)
        }
    }

    private fun playEffect(effectKey: String) {
        val pool = ensurePoolInitialized()
        val soundId = effectSoundIds[effectKey] ?: return
        if (loadedIds.contains(soundId)) {
            pool.play(soundId, 1f, 1f, 1, 0, 1f)
        } else {
            pendingSoundIds.add(soundId)
        }
    }

    companion object {
        const val CHANNEL_NAME = "com.jian.relive/sound_effects"
        private const val TAG = "SoundEffectBridge"
    }
}
