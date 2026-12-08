package com.jian.relive.bridge

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import com.google.gson.Gson
import com.google.gson.reflect.TypeToken
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.face.FaceDetection
import com.google.mlkit.vision.face.FaceDetector
import com.google.mlkit.vision.face.FaceDetectorOptions
import com.google.mlkit.vision.label.ImageLabeling
import com.google.mlkit.vision.label.defaults.ImageLabelerOptions
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withContext
import java.io.File
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicLong
import kotlin.math.sqrt

/**
 * Android 端侧视觉分析（ML Kit 图像标注、人脸闭眼检测与画质哈希）桥接器。
 */
class MediaAnalysisBridge(
    private val context: Context
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    data class AnalysisEntry(
        val id: Long,
        val dHash: Long = 0,
        val blurVariance: Double = 0.0,
        val exposureAvg: Int = 128,
        val solidColorStdDev: Double = 100.0,
        val faceCount: Int = 0,
        val maxFaceSize: Float = 0f,
        val hasClosedEyes: Boolean = false,
        val timestamp: Long = System.currentTimeMillis()
    ) {
        fun toMap(): Map<String, Any> = mapOf(
            "id" to id,
            "dHash" to dHash,
            "blurVariance" to blurVariance,
            "exposureAvg" to exposureAvg,
            "solidColorStdDev" to solidColorStdDev,
            "faceCount" to faceCount,
            "maxFaceSize" to maxFaceSize.toDouble(),
            "hasClosedEyes" to hasClosedEyes,
            "timestamp" to timestamp
        )
    }

    private val gson = Gson()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(Dispatchers.Default + SupervisorJob())
    private val analysisCache = ConcurrentHashMap<Long, AnalysisEntry>()
    private val failedIds = ConcurrentHashMap.newKeySet<Long>()
    private val activeScanGeneration = AtomicLong(0L)

    @Volatile
    private var isCacheLoaded = false

    @Volatile
    private var isScanning = false

    private var scanJob: Job? = null
    @Volatile
    private var eventSink: EventChannel.EventSink? = null
    private var labelMap: Map<String, Map<String, String>>? = null

    init {
        scope.launch(Dispatchers.IO) {
            ensureCacheLoaded()
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "analyzeImageLabels" -> handleAnalyzeImageLabels(call, result)
            "startScan" -> handleStartScan(call, result)
            "stopScan" -> {
                stopScan()
                result.success(null)
            }
            "getAnalysis" -> {
                val id = (call.argument<Number>("id"))?.toLong()
                if (id == null) {
                    result.success(null)
                } else {
                    scope.launch(Dispatchers.IO) {
                        ensureCacheLoaded()
                        val entry = analysisCache[id]?.toMap()
                        withContext(Dispatchers.Main) {
                            result.success(entry)
                        }
                    }
                }
            }
            "getAllAnalysis" -> {
                scope.launch(Dispatchers.IO) {
                    ensureCacheLoaded()
                    val all = analysisCache.mapKeys { it.key.toString() }
                        .mapValues { it.value.toMap() }
                    withContext(Dispatchers.Main) {
                        result.success(all)
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    fun dispose() {
        stopScan()
        scope.cancel()
        eventSink = null
    }

    private fun emitProgress(scanning: Boolean, progress: Float, ratePerMin: Float) {
        mainHandler.post {
            eventSink?.success(
                mapOf(
                    "isScanning" to scanning,
                    "progress" to progress.toDouble(),
                    "scanRatePerMinute" to ratePerMin.toDouble()
                )
            )
        }
    }

    private fun handleAnalyzeImageLabels(call: MethodCall, result: MethodChannel.Result) {
        val uriStr = call.argument<String>("uri") ?: ""
        val langCode = call.argument<String>("languageCode") ?: "en"
        if (uriStr.isEmpty()) {
            result.success(emptyList<String>())
            return
        }

        scope.launch(Dispatchers.IO) {
            ensureLabelMapLoaded()
            val labeler = ImageLabeling.getClient(ImageLabelerOptions.DEFAULT_OPTIONS)
            val labels = try {
                val image = InputImage.fromFilePath(context, Uri.parse(uriStr))
                val rawLabels = labeler.process(image).await()
                rawLabels.filter { it.confidence > 0.75f }
                    .take(3)
                    .map { label ->
                        val text = label.text
                        if (langCode == "en") {
                            text
                        } else {
                            labelMap?.get(text.lowercase(Locale.ROOT))?.get(langCode) ?: text
                        }
                    }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.w(TAG, "图像标签识别失败: ${e.message}")
                emptyList()
            } finally {
                runCatching { labeler.close() }
            }

            withContext(Dispatchers.Main) {
                result.success(labels)
            }
        }
    }

    private fun handleStartScan(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
        if (isScanning) {
            result.success(null)
            return
        }

        val myGeneration = activeScanGeneration.incrementAndGet()
        isScanning = true
        result.success(null)

        scanJob = scope.launch(Dispatchers.IO) {
            val scanStartTimeMs = System.currentTimeMillis()
            var lastRateUpdateMs = scanStartTimeMs
            var lastEmitMs = 0L
            var smoothedRate = 0f

            ensureCacheLoaded()
            val photoItems = items.filter { (it["type"] as? String) == "photo" }
            val total = photoItems.size
            if (total == 0) {
                if (activeScanGeneration.get() == myGeneration) {
                    isScanning = false
                    emitProgress(false, 1f, 0f)
                }
                return@launch
            }

            val initialAnalyzed = photoItems.count { entry ->
                val id = (entry["id"] as? Number)?.toLong()
                id != null && (analysisCache.containsKey(id) || failedIds.contains(id))
            }
            emitProgress(true, initialAnalyzed.toFloat() / total, 0f)

            val pending = photoItems.filter { entry ->
                val id = (entry["id"] as? Number)?.toLong()
                id != null && !analysisCache.containsKey(id) && !failedIds.contains(id)
            }
            if (pending.isEmpty()) {
                if (activeScanGeneration.get() == myGeneration) {
                    isScanning = false
                    emitProgress(false, 1f, 0f)
                }
                return@launch
            }

            val faceOptions = FaceDetectorOptions.Builder()
                .setPerformanceMode(FaceDetectorOptions.PERFORMANCE_MODE_FAST)
                .setLandmarkMode(FaceDetectorOptions.LANDMARK_MODE_NONE)
                .setClassificationMode(FaceDetectorOptions.CLASSIFICATION_MODE_ALL)
                .build()
            val detector = FaceDetection.getClient(faceOptions)

            try {
                var analyzedCount = 0
                val coreCount = Runtime.getRuntime().availableProcessors()
                val parallelism = (coreCount / 2).coerceIn(1, 3)
                val dispatcher = Dispatchers.Default.limitedParallelism(parallelism)
                val batchSize = (parallelism * 4).coerceAtLeast(4)

                for (chunk in pending.chunked(batchSize)) {
                    if (!isActive || activeScanGeneration.get() != myGeneration) break
                    val batchStart = System.currentTimeMillis()
                    val results = chunk.map { entry ->
                        async(dispatcher) {
                            val id = (entry["id"] as Number).toLong()
                            val uriStr = entry["uri"] as? String ?: ""
                            id to analyzeSingleItem(id, Uri.parse(uriStr), detector)
                        }
                    }.awaitAll()

                    for ((id, entry) in results) {
                        if (entry != null) {
                            analysisCache[entry.id] = entry
                        } else {
                            failedIds.add(id)
                        }
                        analyzedCount++
                    }

                    val now = System.currentTimeMillis()
                    if (analyzedCount >= 3 && now - lastRateUpdateMs >= 1000L) {
                        val elapsedMin = maxOf(1f / 60f, (now - scanStartTimeMs) / 60000f)
                        val rawRate = analyzedCount / elapsedMin
                        smoothedRate = if (smoothedRate == 0f) rawRate else smoothedRate * 0.7f + rawRate * 0.3f
                        lastRateUpdateMs = now
                    }
                    if (now - lastEmitMs >= 250L || analyzedCount == pending.size) {
                        val progress = (initialAnalyzed + analyzedCount).toFloat() / total
                        emitProgress(true, progress.coerceIn(0f, 1f), smoothedRate)
                        lastEmitMs = now
                    }
                    if (analyzedCount % 20 < batchSize) {
                        saveCache()
                    }

                    val batchElapsed = System.currentTimeMillis() - batchStart
                    val targetPerItemMs = if (parallelism > 1) 28L else 40L
                    val extraDelay = (targetPerItemMs * chunk.size - batchElapsed).coerceIn(0L, 120L)
                    if (extraDelay > 0L) {
                        delay(extraDelay)
                    }
                }
                saveCache()
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.e(TAG, "批量视觉分析异常", e)
            } finally {
                runCatching { detector.close() }
                if (activeScanGeneration.get() == myGeneration) {
                    isScanning = false
                    emitProgress(false, 1f, 0f)
                }
            }
        }
    }

    private fun stopScan() {
        activeScanGeneration.incrementAndGet()
        scanJob?.cancel()
        if (isScanning) {
            isScanning = false
            emitProgress(false, 0f, 0f)
        }
    }

    private fun ensureLabelMapLoaded() {
        if (labelMap != null) return
        try {
            val json = context.assets.open("imagenet_labels_localized.json").bufferedReader().use { it.readText() }
            val type = object : TypeToken<Map<String, Map<String, String>>>() {}.type
            labelMap = gson.fromJson(json, type)
        } catch (e: Exception) {
            Log.d(TAG, "未附带自定义图像标签词典，使用默认标签: ${e.message}")
            labelMap = emptyMap()
        }
    }

    private fun ensureCacheLoaded() {
        if (isCacheLoaded) return
        synchronized(this) {
            if (isCacheLoaded) return
            try {
                val file = File(context.filesDir, CACHE_FILE)
                if (file.exists()) {
                    val json = file.readText()
                    val type = object : TypeToken<Map<Long, AnalysisEntry>>() {}.type
                    val loaded: Map<Long, AnalysisEntry>? = gson.fromJson(json, type)
                    if (loaded != null) {
                        analysisCache.putAll(loaded)
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "加载分析缓存失败，重置索引", e)
            } finally {
                isCacheLoaded = true
            }
        }
    }

    private fun saveCache() {
        try {
            val file = File(context.filesDir, CACHE_FILE)
            val tempFile = File(context.filesDir, "$CACHE_FILE.tmp")
            tempFile.writeText(gson.toJson(analysisCache))
            if (file.exists()) {
                file.delete()
            }
            tempFile.renameTo(file)
        } catch (e: Exception) {
            Log.e(TAG, "保存分析缓存失败", e)
        }
    }

    private suspend fun analyzeSingleItem(
        id: Long,
        uri: Uri,
        detector: FaceDetector
    ): AnalysisEntry? = withContext(Dispatchers.IO) {
        var bitmap: Bitmap? = null
        var scaled100: Bitmap? = null
        var scaled9x8: Bitmap? = null

        try {
            val options = BitmapFactory.Options().apply {
                inSampleSize = 4
                inJustDecodeBounds = false
            }
            context.contentResolver.openInputStream(uri)?.use { stream ->
                bitmap = BitmapFactory.decodeStream(stream, null, options)
            }
            val currentBitmap = bitmap ?: return@withContext null

            scaled9x8 = Bitmap.createScaledBitmap(currentBitmap, 9, 8, true)
            val dHash = computeDHash(scaled9x8)

            scaled100 = Bitmap.createScaledBitmap(currentBitmap, 100, 100, true)
            val solidStdDev = computeSolidColorStdDev(scaled100)
            val exposure = computeAverageLuminance(scaled100)
            val blurVar = computeBlurVariance(scaled100)

            val (faces, maxFaceSize, closedEyes) = detectFaces(currentBitmap, detector)
            AnalysisEntry(
                id = id,
                dHash = dHash,
                blurVariance = blurVar,
                exposureAvg = exposure,
                solidColorStdDev = solidStdDev,
                faceCount = faces,
                maxFaceSize = maxFaceSize,
                hasClosedEyes = closedEyes
            )
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "分析单张图片失败: id=$id, ${e.message}")
            null
        } finally {
            scaled9x8?.recycle()
            scaled100?.recycle()
            bitmap?.recycle()
        }
    }

    private fun computeDHash(bitmap: Bitmap): Long {
        var hash = 0L
        for (y in 0 until 8) {
            for (x in 0 until 8) {
                val left = bitmap.getPixel(x, y)
                val right = bitmap.getPixel(x + 1, y)
                val leftGray = (Color.red(left) + Color.green(left) + Color.blue(left)) / 3
                val rightGray = (Color.red(right) + Color.green(right) + Color.blue(right)) / 3
                if (leftGray > rightGray) {
                    hash = hash or (1L shl (y * 8 + x))
                }
            }
        }
        return hash
    }

    private fun computeAverageLuminance(bitmap: Bitmap): Int {
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        var totalLum = 0L
        for (pixel in pixels) {
            val r = (pixel shr 16) and 0xFF
            val g = (pixel shr 8) and 0xFF
            val b = pixel and 0xFF
            totalLum += (0.299 * r + 0.587 * g + 0.114 * b).toInt()
        }
        return (totalLum / pixels.size).toInt()
    }

    private fun computeSolidColorStdDev(bitmap: Bitmap): Double {
        val pixels = IntArray(bitmap.width * bitmap.height)
        bitmap.getPixels(pixels, 0, bitmap.width, 0, 0, bitmap.width, bitmap.height)
        var sum = 0L
        var sqSum = 0L
        val count = pixels.size
        for (pixel in pixels) {
            val r = (pixel shr 16) and 0xFF
            val g = (pixel shr 8) and 0xFF
            val b = pixel and 0xFF
            val lum = (0.299 * r + 0.587 * g + 0.114 * b).toInt()
            sum += lum
            sqSum += (lum * lum).toLong()
        }
        val mean = sum.toDouble() / count
        val variance = (sqSum.toDouble() / count) - (mean * mean)
        return sqrt(variance.coerceAtLeast(0.0))
    }

    private fun computeBlurVariance(bitmap: Bitmap): Double {
        val width = bitmap.width
        val height = bitmap.height
        val pixels = IntArray(width * height)
        bitmap.getPixels(pixels, 0, width, 0, 0, width, height)

        val gray = IntArray(width * height)
        for (i in pixels.indices) {
            val p = pixels[i]
            val r = (p shr 16) and 0xFF
            val g = (p shr 8) and 0xFF
            val b = p and 0xFF
            gray[i] = (0.299 * r + 0.587 * g + 0.114 * b).toInt()
        }

        var mean = 0.0
        var count = 0
        val laplacian = IntArray((width - 2) * (height - 2))
        for (y in 1 until height - 1) {
            for (x in 1 until width - 1) {
                val idx = y * width + x
                val lap = gray[idx - 1] + gray[idx + 1] + gray[idx - width] + gray[idx + width] - 4 * gray[idx]
                laplacian[count++] = lap
                mean += lap
            }
        }
        mean /= count
        var variance = 0.0
        for (l in laplacian) {
            variance += (l - mean) * (l - mean)
        }
        return variance / count
    }

    private suspend fun detectFaces(
        bitmap: Bitmap,
        detector: FaceDetector
    ): Triple<Int, Float, Boolean> {
        return try {
            val image = InputImage.fromBitmap(bitmap, 0)
            val faces = detector.process(image).await()
            if (faces.isEmpty()) return Triple(0, 0f, false)

            var hasClosedEyes = false
            var maxFaceSize = 0f
            val imageArea = (bitmap.width * bitmap.height).toFloat()

            for (face in faces) {
                val faceArea = (face.boundingBox.width() * face.boundingBox.height()).toFloat()
                val size = if (imageArea > 0) faceArea / imageArea else 0f
                if (size > maxFaceSize) maxFaceSize = size

                val leftOpen = face.leftEyeOpenProbability
                val rightOpen = face.rightEyeOpenProbability
                if (leftOpen != null && rightOpen != null &&
                    size >= MIN_FACE_SIZE_FOR_CLOSED_EYE &&
                    leftOpen < CLOSED_EYE_PROB_THRESHOLD &&
                    rightOpen < CLOSED_EYE_PROB_THRESHOLD
                ) {
                    hasClosedEyes = true
                }
            }
            Triple(faces.size, maxFaceSize, hasClosedEyes)
        } catch (e: CancellationException) {
            throw e
        } catch (e: Exception) {
            Log.w(TAG, "人脸闭眼检测失败: ${e.message}")
            Triple(0, 0f, false)
        }
    }

    companion object {
        const val METHOD_CHANNEL_NAME = "com.jian.relive/media_analysis"
        const val EVENT_CHANNEL_NAME = "com.jian.relive/media_analysis/events"
        private const val TAG = "MediaAnalysisBridge"
        private const val CACHE_FILE = "media_analysis_cache.json"
        private const val CLOSED_EYE_PROB_THRESHOLD = 0.15f
        private const val MIN_FACE_SIZE_FOR_CLOSED_EYE = 0.04f
    }
}
