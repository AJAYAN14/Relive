package com.jian.relive.bridge

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Log
import androidx.annotation.OptIn
import androidx.exifinterface.media.ExifInterface
import androidx.media3.common.MediaItem as Media3Item
import androidx.media3.common.util.UnstableApi
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.transformer.ProgressHolder
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import kotlin.coroutines.resume
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Android 图片与视频压缩处理桥接器。
 */
class MediaProcessingBridge(
    private val context: Context
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private val mainHandler = Handler(Looper.getMainLooper())
    @Volatile
    private var eventSink: EventChannel.EventSink? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "compressImage" -> handleCompressImage(call, result)
            "compressVideo" -> handleCompressVideo(call, result)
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
        scope.cancel()
        eventSink = null
    }

    private fun emitProgress(mediaId: Long, kind: String, progress: Float) {
        mainHandler.post {
            eventSink?.success(
                mapOf(
                    "mediaId" to mediaId,
                    "kind" to kind,
                    "progress" to progress.coerceIn(0f, 1f).toDouble()
                )
            )
        }
    }

    private fun handleCompressImage(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val itemMap = call.argument<Map<String, Any?>>("item")
        val maxSizePx = call.argument<Int>("maxSizePx") ?: 1920
        val quality = call.argument<Int>("quality") ?: 80
        if (itemMap == null) {
            result.error("invalid_args", "缺少图片媒体参数", null)
            return
        }

        val mediaId = (itemMap["id"] as? Number)?.toLong() ?: 0L
        val originalUri = Uri.parse(itemMap["uri"] as? String ?: "")
        val displayName = itemMap["displayName"] as? String ?: ""
        val dateAdded = (itemMap["dateAdded"] as? Number)?.toLong() ?: 0L

        scope.launch {
            var tempFile: File? = null
            try {
                tempFile = compressImageToTempFile(mediaId, originalUri, maxSizePx, quality)
                if (tempFile == null) {
                    withContext(Dispatchers.Main) {
                        result.error("compress_failed", "图片解码或压缩失败", null)
                    }
                    return@launch
                }

                val outputUri = saveCompressedImage(tempFile, displayName, dateAdded, originalUri)
                if (outputUri == null) {
                    withContext(Dispatchers.Main) {
                        result.error("save_failed", "保存压缩图片到相册失败", null)
                    }
                    return@launch
                }
                val outputSize = queryUriSizeBytes(outputUri) ?: tempFile.length()

                withContext(Dispatchers.Main) {
                    result.success(
                        mapOf(
                            "uri" to outputUri.toString(),
                            "outputSizeBytes" to outputSize
                        )
                    )
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.e(TAG, "图片压缩异常", e)
                withContext(Dispatchers.Main) {
                    result.error("compress_failed", e.message ?: "图片压缩异常", null)
                }
            } finally {
                tempFile?.delete()
            }
        }
    }

    private fun handleCompressVideo(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val itemMap = call.argument<Map<String, Any?>>("item")
        val targetBitrate = call.argument<Int>("targetVideoBitrate") ?: 4_000_000
        if (itemMap == null) {
            result.error("invalid_args", "缺少视频媒体参数", null)
            return
        }

        val mediaId = (itemMap["id"] as? Number)?.toLong() ?: 0L
        val originalUri = Uri.parse(itemMap["uri"] as? String ?: "")
        val displayName = itemMap["displayName"] as? String ?: ""
        val dateAdded = (itemMap["dateAdded"] as? Number)?.toLong() ?: 0L

        scope.launch {
            var tempFile: File? = null
            try {
                tempFile = compressVideoToTempFile(mediaId, originalUri, targetBitrate)
                if (tempFile == null) {
                    withContext(Dispatchers.Main) {
                        result.error("compress_failed", "视频转码压缩失败", null)
                    }
                    return@launch
                }

                val outputSize = tempFile.length()
                val outputUri = saveCompressedVideo(tempFile, displayName, dateAdded)
                if (outputUri == null) {
                    withContext(Dispatchers.Main) {
                        result.error("save_failed", "保存压缩视频到媒体库失败", null)
                    }
                    return@launch
                }

                withContext(Dispatchers.Main) {
                    result.success(
                        mapOf(
                            "uri" to outputUri.toString(),
                            "outputSizeBytes" to outputSize
                        )
                    )
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.e(TAG, "视频压缩异常", e)
                withContext(Dispatchers.Main) {
                    result.error("compress_failed", e.message ?: "视频压缩异常", null)
                }
            } finally {
                tempFile?.delete()
            }
        }
    }

    private fun compressImageToTempFile(
        mediaId: Long,
        uri: Uri,
        maxSizePx: Int,
        quality: Int
    ): File? {
        val resolver = context.contentResolver
        val boundsOptions = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(uri)?.use { stream ->
            BitmapFactory.decodeStream(stream, null, boundsOptions)
        }
        val width = boundsOptions.outWidth
        val height = boundsOptions.outHeight
        if (width <= 0 || height <= 0) return null

        val sampleSize = calculateInSampleSize(width, height, maxSizePx)
        val decodeOptions = BitmapFactory.Options().apply {
            inSampleSize = sampleSize
            inPreferredConfig = Bitmap.Config.ARGB_8888
        }
        var bitmap: Bitmap? = null
        var rotatedBitmap: Bitmap? = null
        var scaledBitmap: Bitmap? = null
        val outputFile = File(context.cacheDir, "image_compress_${mediaId}_${System.currentTimeMillis()}.jpg")
        return try {
            bitmap = resolver.openInputStream(uri)?.use { stream ->
                BitmapFactory.decodeStream(stream, null, decodeOptions)
            } ?: return null

            emitProgress(mediaId, "image", 0.3f)
            rotatedBitmap = rotateBitmapIfNeeded(uri, bitmap)
            scaledBitmap = if (maxSizePx in 1 until Int.MAX_VALUE &&
                (rotatedBitmap.width > maxSizePx || rotatedBitmap.height > maxSizePx)
            ) {
                val scale = maxSizePx.toFloat() / max(rotatedBitmap.width, rotatedBitmap.height).toFloat()
                Bitmap.createScaledBitmap(
                    rotatedBitmap,
                    (rotatedBitmap.width * scale).roundToInt().coerceAtLeast(1),
                    (rotatedBitmap.height * scale).roundToInt().coerceAtLeast(1),
                    true
                )
            } else {
                rotatedBitmap
            }
            emitProgress(mediaId, "image", 0.7f)

            FileOutputStream(outputFile).use { out ->
                scaledBitmap.compress(Bitmap.CompressFormat.JPEG, quality.coerceIn(50, 95), out)
            }

            emitProgress(mediaId, "image", 1f)
            outputFile
        } catch (e: Exception) {
            if (outputFile.exists()) {
                outputFile.delete()
            }
            throw e
        } finally {
            if (scaledBitmap != null && scaledBitmap !== rotatedBitmap && scaledBitmap !== bitmap) {
                scaledBitmap.recycle()
            }
            if (rotatedBitmap != null && rotatedBitmap !== bitmap) {
                rotatedBitmap.recycle()
            }
            bitmap?.recycle()
        }
    }

    private fun calculateInSampleSize(width: Int, height: Int, maxSizePx: Int): Int {
        if (maxSizePx <= 0 || maxSizePx >= Int.MAX_VALUE / 2) {
            return 1
        }
        var inSampleSize = 1
        if (height > maxSizePx || width > maxSizePx) {
            val halfHeight = height / 2
            val halfWidth = width / 2
            while (halfHeight / inSampleSize >= maxSizePx && halfWidth / inSampleSize >= maxSizePx) {
                inSampleSize *= 2
            }
        }
        return inSampleSize.coerceAtLeast(1)
    }

    private fun rotateBitmapIfNeeded(uri: Uri, bitmap: Bitmap): Bitmap {
        val orientation = context.contentResolver.openInputStream(uri)?.use { stream ->
            ExifInterface(stream).getAttributeInt(
                ExifInterface.TAG_ORIENTATION,
                ExifInterface.ORIENTATION_NORMAL
            )
        } ?: ExifInterface.ORIENTATION_NORMAL

        val matrix = Matrix()
        when (orientation) {
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
            else -> return bitmap
        }
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, matrix, true)
    }

    private fun saveCompressedImage(
        tempFile: File,
        originalName: String,
        originalDateAdded: Long,
        originalUri: Uri
    ): Uri? {
        val resolver = context.contentResolver
        val baseName = if (originalName.isBlank()) {
            "image_${System.currentTimeMillis()}"
        } else {
            originalName.substringBeforeLast(".")
        }
        val fileName = "${baseName}_compressed.jpg"

        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            if (originalDateAdded > 0) {
                put(MediaStore.Images.Media.DATE_ADDED, originalDateAdded)
                put(MediaStore.Images.Media.DATE_MODIFIED, originalDateAdded)
                put(MediaStore.Images.Media.DATE_TAKEN, originalDateAdded * 1000)
            }
            put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/Relive")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }

        val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: return null
        try {
            val outputStream = resolver.openOutputStream(uri)
                ?: throw IllegalStateException("无法打开相册图片输出流")
            outputStream.use { out ->
                tempFile.inputStream().use { input -> input.copyTo(out) }
            }
        } catch (e: Exception) {
            runCatching { resolver.delete(uri, null, null) }
            Log.e(TAG, "写入压缩图片至 MediaStore 失败: ${e.message}", e)
            return null
        }

        try {
            val originalExif = resolver.openInputStream(originalUri)?.use { ExifInterface(it) }
            val pfd = resolver.openFileDescriptor(uri, "rw")
            if (pfd != null) {
                pfd.use {
                    val targetExif = ExifInterface(it.fileDescriptor)
                    val tags = listOf(
                        ExifInterface.TAG_MAKE, ExifInterface.TAG_MODEL, ExifInterface.TAG_SOFTWARE,
                        ExifInterface.TAG_F_NUMBER, ExifInterface.TAG_APERTURE_VALUE, ExifInterface.TAG_EXPOSURE_TIME,
                        ExifInterface.TAG_SHUTTER_SPEED_VALUE, ExifInterface.TAG_PHOTOGRAPHIC_SENSITIVITY,
                        ExifInterface.TAG_FOCAL_LENGTH, ExifInterface.TAG_FOCAL_LENGTH_IN_35MM_FILM,
                        ExifInterface.TAG_WHITE_BALANCE, ExifInterface.TAG_FLASH,
                        ExifInterface.TAG_GPS_LATITUDE, ExifInterface.TAG_GPS_LONGITUDE,
                        ExifInterface.TAG_GPS_LATITUDE_REF, ExifInterface.TAG_GPS_LONGITUDE_REF,
                        ExifInterface.TAG_GPS_ALTITUDE, ExifInterface.TAG_GPS_ALTITUDE_REF,
                        ExifInterface.TAG_DATETIME_ORIGINAL, ExifInterface.TAG_SUBSEC_TIME_ORIGINAL,
                        ExifInterface.TAG_IMAGE_UNIQUE_ID
                    )
                    tags.forEach { tag ->
                        val v = originalExif?.getAttribute(tag)
                        if (v != null) targetExif.setAttribute(tag, v)
                    }
                    targetExif.setAttribute(
                        ExifInterface.TAG_ORIENTATION,
                        ExifInterface.ORIENTATION_NORMAL.toString()
                    )
                    targetExif.saveAttributes()
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "复制压缩图片 EXIF 属性失败: ${e.message}")
        }

        val pendingValues = ContentValues().apply {
            put(MediaStore.Images.Media.IS_PENDING, 0)
        }
        resolver.update(uri, pendingValues, null, null)
        return uri
    }

    @OptIn(UnstableApi::class)
    private suspend fun compressVideoToTempFile(
        mediaId: Long,
        uri: Uri,
        targetVideoBitrate: Int
    ): File? = withContext(Dispatchers.Main) {
        suspendCancellableCoroutine { continuation ->
            val outputFile = File(context.cacheDir, "video_compress_${mediaId}_${System.currentTimeMillis()}.mp4")
            val encoderFactory = DefaultEncoderFactory.Builder(context)
                .setRequestedVideoEncoderSettings(
                    VideoEncoderSettings.Builder()
                        .setBitrate(targetVideoBitrate)
                        .build()
                )
                .build()
            val transformer = Transformer.Builder(context)
                .setEncoderFactory(encoderFactory)
                .build()

            var progressJob: Job? = null
            progressJob = scope.launch(Dispatchers.Main) {
                val progressHolder = ProgressHolder()
                while (isActive) {
                    val state = transformer.getProgress(progressHolder)
                    if (state == Transformer.PROGRESS_STATE_AVAILABLE) {
                        emitProgress(mediaId, "video", progressHolder.progress / 100f)
                    }
                    delay(300)
                }
            }

            val listener = object : Transformer.Listener {
                override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                    transformer.removeListener(this)
                    progressJob.cancel()
                    emitProgress(mediaId, "video", 1f)
                    if (continuation.isActive) continuation.resume(outputFile)
                }

                override fun onError(
                    composition: Composition,
                    exportResult: ExportResult,
                    exportException: ExportException
                ) {
                    Log.e(TAG, "Media3 Transformer 视频压缩失败", exportException)
                    transformer.removeListener(this)
                    progressJob.cancel()
                    outputFile.delete()
                    emitProgress(mediaId, "video", 0f)
                    if (continuation.isActive) continuation.resume(null)
                }
            }

            try {
                transformer.addListener(listener)
                transformer.start(Media3Item.fromUri(uri), outputFile.absolutePath)
            } catch (e: Exception) {
                Log.e(TAG, "启动视频压缩失败", e)
                transformer.removeListener(listener)
                progressJob.cancel()
                outputFile.delete()
                emitProgress(mediaId, "video", 0f)
                if (continuation.isActive) continuation.resume(null)
                return@suspendCancellableCoroutine
            }

            continuation.invokeOnCancellation {
                mainHandler.post {
                    runCatching {
                        transformer.removeListener(listener)
                        transformer.cancel()
                    }
                    progressJob.cancel()
                    outputFile.delete()
                }
            }
        }
    }

    private fun saveCompressedVideo(
        tempFile: File,
        originalName: String,
        originalDateAdded: Long
    ): Uri? {
        val resolver = context.contentResolver
        val baseName = if (originalName.isBlank()) {
            "video_${System.currentTimeMillis()}"
        } else {
            originalName.substringBeforeLast(".")
        }
        val fileName = "${baseName}_compressed.mp4"

        val values = ContentValues().apply {
            put(MediaStore.Video.Media.DISPLAY_NAME, fileName)
            put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
            if (originalDateAdded > 0) {
                put(MediaStore.Video.Media.DATE_ADDED, originalDateAdded)
                put(MediaStore.Video.Media.DATE_MODIFIED, originalDateAdded)
                put(MediaStore.Video.Media.DATE_TAKEN, originalDateAdded * 1000)
            }
            put(MediaStore.Video.Media.RELATIVE_PATH, "Movies/Relive")
            put(MediaStore.Video.Media.IS_PENDING, 1)
        }

        val uri = resolver.insert(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, values) ?: return null
        try {
            val outputStream = resolver.openOutputStream(uri)
                ?: throw IllegalStateException("无法打开相册视频输出流")
            outputStream.use { out ->
                tempFile.inputStream().use { input -> input.copyTo(out) }
            }
        } catch (e: Exception) {
            runCatching { resolver.delete(uri, null, null) }
            Log.e(TAG, "写入压缩视频至 MediaStore 失败: ${e.message}", e)
            return null
        }

        val pendingValues = ContentValues().apply {
            put(MediaStore.Video.Media.IS_PENDING, 0)
        }
        resolver.update(uri, pendingValues, null, null)
        return uri
    }

    private fun queryUriSizeBytes(uri: Uri): Long? {
        return runCatching {
            context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { afd ->
                val len = afd.length
                if (len > 0) len else null
            }
        }.getOrNull()
    }

    companion object {
        const val METHOD_CHANNEL_NAME = "com.jian.relive/media_processing"
        const val EVENT_CHANNEL_NAME = "com.jian.relive/media_processing/events"
        private const val TAG = "MediaProcessingBridge"
    }
}
