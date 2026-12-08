package com.jian.relive.bridge

import android.app.Activity
import android.content.ClipData
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.Log
import android.util.Size
import androidx.exifinterface.media.ExifInterface
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import kotlin.math.roundToInt

/**
 * Android 15 媒体库查询、缩略图按需加载、EXIF 读取、文件批处理与系统分享桥接器。
 */
class MediaLibraryBridge(
    private val activity: Activity
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var pendingIntentResult: MethodChannel.Result? = null
    private var motionEventSink: EventChannel.EventSink? = null
    private var motionScanJob: Job? = null
    private val pendingLiveIdsLock = Any()
    private val pendingLivePhotoIds = LinkedHashSet<Long>()

    private data class RawMediaItem(
        val id: Long,
        val date: Long,
        val type: String,
        val size: Long,
        val width: Int,
        val height: Int,
        val mime: String,
        val name: String,
        val uri: Uri,
        val bucketName: String,
        val duration: Long,
        val path: String
    )

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "fetchAllMedia" -> handleFetchAllMedia(result)
            "loadExif" -> handleLoadExif(call, result)
            "loadThumbnail" -> handleLoadThumbnail(call, result)
            "loadVideoDurationMs" -> handleLoadVideoDurationMs(call, result)
            "moveMedia" -> handleMoveMedia(call, result)
            "deleteMedia" -> handleDeleteMedia(call, result)
            "shareMedia" -> handleShareMedia(call, result)
            "extractMotionPhotoVideo" -> handleExtractMotionPhotoVideo(call, result)
            "resolvePlayableVideoUri" -> handleResolvePlayableVideoUri(call, result)
            else -> result.notImplemented()
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int): Boolean {
        if (requestCode != REQUEST_CODE_MEDIA_CONFIRM) {
            return false
        }
        val callback = pendingIntentResult
        pendingIntentResult = null
        callback?.success(resultCode == Activity.RESULT_OK)
        return true
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        motionEventSink = events
        flushPendingLivePhotos()
    }

    override fun onCancel(arguments: Any?) {
        motionEventSink = null
    }

    fun dispose() {
        motionScanJob?.cancel()
        motionEventSink = null
        scope.cancel()
    }

    private fun handleFetchAllMedia(result: MethodChannel.Result) {
        scope.launch {
            try {
                val (items, unscannedPhotos) = queryAllMedia()
                withContext(Dispatchers.Main) {
                    result.success(items)
                }
                startMotionPhotoScan(unscannedPhotos)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                Log.e(TAG, "查询相册媒体失败", e)
                withContext(Dispatchers.Main) {
                    result.error("query_failed", e.message ?: "查询相册失败", null)
                }
            }
        }
    }

    private fun queryAllMedia(): Pair<List<Map<String, Any?>>, List<RawMediaItem>> {
        val context = activity.applicationContext
        MotionPhotoHelper.initCache(context)

        val projection = arrayOf(
            MediaStore.Files.FileColumns._ID,
            MediaStore.Files.FileColumns.DATE_ADDED,
            MediaStore.Files.FileColumns.MEDIA_TYPE,
            MediaStore.Files.FileColumns.SIZE,
            MediaStore.Files.FileColumns.WIDTH,
            MediaStore.Files.FileColumns.HEIGHT,
            MediaStore.Files.FileColumns.MIME_TYPE,
            MediaStore.Files.FileColumns.DISPLAY_NAME,
            MediaStore.Images.Media.BUCKET_DISPLAY_NAME,
            MediaStore.MediaColumns.DURATION,
            MediaStore.Files.FileColumns.DATA
        )
        val selection =
            "(${MediaStore.Files.FileColumns.MEDIA_TYPE}=? OR ${MediaStore.Files.FileColumns.MEDIA_TYPE}=?) AND ${MediaStore.MediaColumns.IS_TRASHED}=0"
        val selectionArgs = arrayOf(
            MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE.toString(),
            MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO.toString()
        )

        val rawItems = mutableListOf<RawMediaItem>()
        context.contentResolver.query(
            MediaStore.Files.getContentUri("external"),
            projection,
            selection,
            selectionArgs,
            null
        )?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
            val dateCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_ADDED)
            val typeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MEDIA_TYPE)
            val sizeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.SIZE)
            val wCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.WIDTH)
            val hCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.HEIGHT)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DISPLAY_NAME)
            val bucketNameCol = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.BUCKET_DISPLAY_NAME)
            val durationCol = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DURATION)
            val pathCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATA)

            while (cursor.moveToNext()) {
                val bucketName = cursor.getString(bucketNameCol) ?: ""
                if (bucketName.contains("WeChat", true) ||
                    bucketName.contains("WeiXin", true) ||
                    bucketName.contains("QQ", true) ||
                    bucketName.contains("Tencent", true)
                ) {
                    continue
                }

                val id = cursor.getLong(idCol)
                val date = cursor.getLong(dateCol)
                val typeInt = cursor.getInt(typeCol)
                val size = cursor.getLong(sizeCol)
                val w = cursor.getInt(wCol)
                val h = cursor.getInt(hCol)
                val mime = cursor.getString(mimeCol) ?: ""
                val name = cursor.getString(nameCol) ?: ""
                val bucketDisplay = cursor.getString(bucketNameCol) ?: "Unknown"
                val duration = cursor.getLong(durationCol)
                val path = cursor.getString(pathCol) ?: ""

                val type = if (typeInt == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO) "video" else "photo"
                val contentUri = if (type == "video") {
                    ContentUris.withAppendedId(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, id)
                } else {
                    ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
                }

                rawItems.add(
                    RawMediaItem(
                        id = id,
                        date = date,
                        type = type,
                        size = size,
                        width = w,
                        height = h,
                        mime = mime,
                        name = name,
                        uri = contentUri,
                        bucketName = bucketDisplay,
                        duration = duration,
                        path = path
                    )
                )
            }
        }

        val resultMaps = mutableListOf<Map<String, Any?>>()
        val unscannedPhotos = mutableListOf<RawMediaItem>()
        val grouped = rawItems.groupBy { "${it.bucketName}_${it.name.substringBeforeLast(".")}" }

        grouped.forEach { (_, group) ->
            val photos = group.filter { it.type == "photo" }
            val videos = group.filter { it.type == "video" }

            if (photos.isNotEmpty() && videos.isNotEmpty()) {
                val photo = photos.first()
                val video = videos.first()
                resultMaps.add(
                    mapOf(
                        "id" to photo.id,
                        "uri" to photo.uri.toString(),
                        "type" to "photo",
                        "dateAdded" to photo.date,
                        "size" to (photo.size + video.size),
                        "width" to photo.width,
                        "height" to photo.height,
                        "mimeType" to photo.mime,
                        "displayName" to photo.name,
                        "resolution" to "${photo.width}x${photo.height}",
                        "isLivePhoto" to true,
                        "livePhotoVideoUri" to video.uri.toString(),
                        "livePhotoVideoId" to video.id,
                        "bucketName" to photo.bucketName,
                        "duration" to video.duration,
                        "path" to photo.path
                    )
                )

                val remaining = photos.drop(1) + videos.drop(1)
                remaining.forEach { item ->
                    val known = if (item.type == "photo") {
                        MotionPhotoHelper.isKnownMotionPhoto(item.id)
                    } else {
                        false
                    }
                    if (item.type == "photo" && known == null && item.size >= MotionPhotoHelper.MIN_SCAN_SIZE) {
                        unscannedPhotos.add(item)
                    }
                    resultMaps.add(item.toMap(known ?: false))
                }
            } else {
                group.forEach { item ->
                    val known = if (item.type == "photo") {
                        MotionPhotoHelper.isKnownMotionPhoto(item.id)
                    } else {
                        false
                    }
                    if (item.type == "photo" && known == null && item.size >= MotionPhotoHelper.MIN_SCAN_SIZE) {
                        unscannedPhotos.add(item)
                    }
                    resultMaps.add(item.toMap(known ?: false))
                }
            }
        }

        resultMaps.shuffle()
        return resultMaps to unscannedPhotos
    }

    private fun startMotionPhotoScan(unscannedPhotos: List<RawMediaItem>) {
        motionScanJob?.cancel()
        if (unscannedPhotos.isEmpty()) return

        val context = activity.applicationContext
        val sortedTargets = unscannedPhotos.sortedByDescending { it.date }
        motionScanJob = scope.launch {
            var scannedCount = 0
            var dirtySinceFlush = 0
            for (photo in sortedTargets) {
                if (!isActive) break
                val isMotion = MotionPhotoHelper.isMotionPhoto(
                    context = context,
                    id = photo.id,
                    uri = photo.uri,
                    path = photo.path,
                    fileSize = photo.size
                )
                if (isMotion) {
                    synchronized(pendingLiveIdsLock) {
                        pendingLivePhotoIds.add(photo.id)
                    }
                    dirtySinceFlush++
                }
                scannedCount++
                if (dirtySinceFlush >= 10 || (scannedCount % 30 == 0 && dirtySinceFlush > 0)) {
                    dirtySinceFlush = 0
                    flushPendingLivePhotos()
                }
                if (scannedCount % 50 == 0) {
                    MotionPhotoHelper.persistCache(context)
                }
            }
            if (scannedCount > 0) {
                MotionPhotoHelper.persistCache(context)
                flushPendingLivePhotos()
            }
        }
    }

    private fun flushPendingLivePhotos() {
        val batch: List<Long>
        synchronized(pendingLiveIdsLock) {
            if (pendingLivePhotoIds.isEmpty()) return
            if (motionEventSink == null) return
            batch = pendingLivePhotoIds.toList()
            pendingLivePhotoIds.clear()
        }
        mainHandler.post {
            motionEventSink?.success(batch)
        }
    }

    private fun RawMediaItem.toMap(isMotion: Boolean): Map<String, Any?> = mapOf(
        "id" to id,
        "uri" to uri.toString(),
        "type" to type,
        "dateAdded" to date,
        "size" to size,
        "width" to width,
        "height" to height,
        "mimeType" to mime,
        "displayName" to name,
        "resolution" to "${width}x$height",
        "isLivePhoto" to isMotion,
        "bucketName" to bucketName,
        "duration" to duration,
        "path" to path
    )

    private fun handleLoadExif(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val rawMap = call.arguments as? Map<String, Any?>
        if (rawMap == null) {
            result.error("invalid_args", "缺少媒体实体参数", null)
            return
        }
        val uriString = rawMap["uri"] as? String ?: ""
        val type = rawMap["type"] as? String ?: "photo"
        if (type != "photo" || uriString.isEmpty()) {
            result.success(rawMap)
            return
        }

        scope.launch {
            val updated = rawMap.toMutableMap()
            try {
                val uri = Uri.parse(uriString)
                activity.contentResolver.openInputStream(uri)?.use { stream ->
                    val exif = ExifInterface(stream)
                    val cameraMake = exif.getAttribute(ExifInterface.TAG_MAKE).orEmpty()
                    val cameraModel = exif.getAttribute(ExifInterface.TAG_MODEL).orEmpty()
                    val cameraDesc = when {
                        cameraMake.isNotEmpty() && cameraModel.isNotEmpty() -> {
                            if (cameraModel.startsWith(cameraMake, ignoreCase = true)) {
                                cameraModel
                            } else {
                                "$cameraMake $cameraModel"
                            }
                        }
                        cameraModel.isNotEmpty() -> cameraModel
                        cameraMake.isNotEmpty() -> cameraMake
                        else -> "--"
                    }

                    val iso = exif.getAttribute(ExifInterface.TAG_PHOTOGRAPHIC_SENSITIVITY) ?: "--"
                    val rawShutter = exif.getAttribute(ExifInterface.TAG_EXPOSURE_TIME) ?: "--"
                    val shutter = formatShutterSpeed(rawShutter)
                    val rawFocalLength = exif.getAttribute(ExifInterface.TAG_FOCAL_LENGTH) ?: "--"
                    val focalLength = formatFocalLength(rawFocalLength)
                    val aperture = exif.getAttribute(ExifInterface.TAG_F_NUMBER)?.let { "f/$it" } ?: "--"

                    updated["camera"] = cameraDesc
                    updated["iso"] = iso
                    updated["shutter"] = shutter
                    updated["focalLength"] = focalLength
                    updated["aperture"] = aperture
                }
            } catch (e: Exception) {
                Log.w(TAG, "读取 EXIF 参数失败: ${e.message}")
            }

            withContext(Dispatchers.Main) {
                result.success(updated)
            }
        }
    }

    private fun handleLoadThumbnail(call: MethodCall, result: MethodChannel.Result) {
        val uriStr = call.argument<String>("uri") ?: ""
        val width = (call.argument<Int>("width") ?: 256).coerceIn(32, 2048)
        val height = (call.argument<Int>("height") ?: 256).coerceIn(32, 2048)
        val isVideo = call.argument<Boolean>("isVideo") ?: false

        if (uriStr.isEmpty()) {
            result.success(null)
            return
        }

        scope.launch {
            var bytes: ByteArray? = null
            var bitmap: Bitmap? = null
            try {
                val uri = Uri.parse(uriStr)
                bitmap = try {
                    activity.contentResolver.loadThumbnail(uri, Size(width, height), null)
                } catch (e: Exception) {
                    if (isVideo) {
                        extractVideoFrame(uri, width, height)
                    } else {
                        Log.w(TAG, "loadThumbnail 失败: ${e.message}")
                        null
                    }
                }
                if (bitmap != null) {
                    val out = ByteArrayOutputStream()
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 85, out)
                    bytes = out.toByteArray()
                }
            } catch (e: Exception) {
                Log.w(TAG, "编码缩略图失败: ${e.message}")
            } finally {
                bitmap?.recycle()
            }

            withContext(Dispatchers.Main) {
                result.success(bytes)
            }
        }
    }

    private fun extractVideoFrame(uri: Uri, width: Int, height: Int): Bitmap? {
        val retriever = MediaMetadataRetriever()
        return try {
            retriever.setDataSource(activity, uri)
            retriever.getScaledFrameAtTime(-1, MediaMetadataRetriever.OPTION_CLOSEST_SYNC, width, height)
        } catch (e: Exception) {
            Log.w(TAG, "提取视频缩略帧失败: ${e.message}")
            null
        } finally {
            retriever.release()
        }
    }

    private fun handleLoadVideoDurationMs(call: MethodCall, result: MethodChannel.Result) {
        val uriStr = call.argument<String>("uri") ?: ""
        if (uriStr.isEmpty()) {
            result.success(null)
            return
        }

        scope.launch {
            val retriever = MediaMetadataRetriever()
            val duration: Long? = try {
                retriever.setDataSource(activity, Uri.parse(uriStr))
                retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
            } catch (e: Exception) {
                Log.w(TAG, "读取视频时长失败: ${e.message}")
                null
            } finally {
                retriever.release()
            }
            withContext(Dispatchers.Main) {
                result.success(duration)
            }
        }
    }

    private fun handleMoveMedia(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
        val destinationFolder = call.argument<String>("destinationFolder") ?: ""
        if (items.isEmpty()) {
            result.success(true)
            return
        }

        scope.launch {
            try {
                val hasManageStorage = Environment.isExternalStorageManager()
                if (hasManageStorage) {
                    val targetDir = File(Environment.getExternalStorageDirectory(), destinationFolder)
                    if (!targetDir.exists()) {
                        targetDir.mkdirs()
                    }
                    items.forEach { itemMap ->
                        val uriStr = itemMap["uri"] as? String ?: return@forEach
                        val uri = Uri.parse(uriStr)
                        val sourcePath = getPathFromUri(uri) ?: (itemMap["path"] as? String)
                        if (!sourcePath.isNullOrEmpty()) {
                            val sourceFile = File(sourcePath)
                            val destFile = File(targetDir, sourceFile.name)
                            if (sourceFile.exists()) {
                                if (sourceFile.renameTo(destFile)) {
                                    scanFiles(destFile.absolutePath, sourceFile.absolutePath)
                                } else {
                                    sourceFile.inputStream().use { input ->
                                        destFile.outputStream().use { output ->
                                            input.copyTo(output)
                                        }
                                    }
                                    if (destFile.exists() && destFile.length() == sourceFile.length()) {
                                        sourceFile.delete()
                                        scanFiles(destFile.absolutePath, sourceFile.absolutePath)
                                    }
                                }
                            }
                        }
                    }
                    withContext(Dispatchers.Main) {
                        result.success(true)
                    }
                    return@launch
                }

                val failedUris = mutableListOf<Uri>()
                items.forEach { itemMap ->
                    val uriStr = itemMap["uri"] as? String ?: return@forEach
                    val uri = Uri.parse(uriStr)
                    try {
                        val values = ContentValues().apply {
                            put(MediaStore.MediaColumns.RELATIVE_PATH, destinationFolder)
                        }
                        activity.contentResolver.update(uri, values, null, null)
                    } catch (e: Exception) {
                        Log.w(TAG, "直接更新 RELATIVE_PATH 失败，转入写授权请求: ${e.message}")
                        failedUris.add(uri)
                    }
                }

                if (failedUris.isEmpty()) {
                    withContext(Dispatchers.Main) {
                        result.success(true)
                    }
                } else {
                    val sender = MediaStore.createWriteRequest(activity.contentResolver, failedUris).intentSender
                    withContext(Dispatchers.Main) {
                        launchIntentSender(sender, result)
                    }
                }
            } catch (e: Exception) {
                Log.e(TAG, "移动媒体异常", e)
                withContext(Dispatchers.Main) {
                    result.error("move_failed", e.message ?: "移动媒体失败", null)
                }
            }
        }
    }

    private fun handleDeleteMedia(call: MethodCall, result: MethodChannel.Result) {
        val uriStrings = call.argument<List<String>>("uris") ?: emptyList()
        val moveToTrash = call.argument<Boolean>("moveToTrash") ?: true
        if (uriStrings.isEmpty()) {
            result.success(true)
            return
        }

        val uris = uriStrings.map(Uri::parse)
        scope.launch {
            try {
                if (Environment.isExternalStorageManager()) {
                    uris.forEach { uri ->
                        try {
                            activity.contentResolver.delete(uri, null, null)
                        } catch (e: Exception) {
                            Log.w(TAG, "删除单个 URI 失败: $uri, ${e.message}")
                        }
                    }
                    withContext(Dispatchers.Main) {
                        result.success(true)
                    }
                    return@launch
                }

                val pendingIntent = if (moveToTrash) {
                    MediaStore.createTrashRequest(activity.contentResolver, uris, true)
                } else {
                    MediaStore.createDeleteRequest(activity.contentResolver, uris)
                }
                withContext(Dispatchers.Main) {
                    launchIntentSender(pendingIntent.intentSender, result)
                }
            } catch (e: Exception) {
                Log.e(TAG, "删除媒体异常", e)
                withContext(Dispatchers.Main) {
                    result.error("delete_failed", e.message ?: "删除媒体失败", null)
                }
            }
        }
    }

    private fun launchIntentSender(
        intentSender: android.content.IntentSender,
        result: MethodChannel.Result
    ) {
        if (pendingIntentResult != null) {
            result.error("request_in_progress", "已有系统媒体确认框正在等待结果", null)
            return
        }
        pendingIntentResult = result
        try {
            activity.startIntentSenderForResult(
                intentSender,
                REQUEST_CODE_MEDIA_CONFIRM,
                null,
                0,
                0,
                0
            )
        } catch (e: Exception) {
            pendingIntentResult = null
            result.error("intent_sender_failed", e.message ?: "唤起系统确认弹窗失败", null)
        }
    }

    private fun handleShareMedia(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val rawMap = call.arguments as? Map<String, Any?>
        if (rawMap == null) {
            result.error("invalid_args", "缺少媒体参数", null)
            return
        }
        val uri = Uri.parse(rawMap["uri"] as? String ?: "")
        val type = rawMap["type"] as? String ?: "photo"
        val mimeType = rawMap["mimeType"] as? String ?: ""
        val displayName = (rawMap["displayName"] as? String)?.trim().orEmpty().ifEmpty {
            if (type == "video") "video_${rawMap["id"]}.mp4" else "image_${rawMap["id"]}.jpg"
        }

        val intent = Intent(Intent.ACTION_SEND).apply {
            this.type = when {
                mimeType.isNotEmpty() -> mimeType
                type == "video" -> "video/*"
                else -> "image/*"
            }
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_TITLE, displayName)
            putExtra(Intent.EXTRA_SUBJECT, displayName)
            clipData = ClipData.newUri(activity.contentResolver, displayName, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        val chooser = Intent.createChooser(intent, null)
        if (intent.resolveActivity(activity.packageManager) != null) {
            activity.startActivity(chooser)
        }
        result.success(null)
    }

    private fun handleExtractMotionPhotoVideo(call: MethodCall, result: MethodChannel.Result) {
        @Suppress("UNCHECKED_CAST")
        val rawMap = call.arguments as? Map<String, Any?>
        if (rawMap == null) {
            result.success(null)
            return
        }
        val id = (rawMap["id"] as? Number)?.toLong() ?: 0L
        val uriStr = rawMap["uri"] as? String ?: ""
        val path = rawMap["path"] as? String
        val fileSize = (rawMap["size"] as? Number)?.toLong() ?: 0L
        val isLive = (rawMap["isLivePhoto"] as? Boolean) ?: false
        val liveVideoUri = rawMap["livePhotoVideoUri"] as? String

        if (uriStr.isEmpty()) {
            result.success(null)
            return
        }

        scope.launch {
            val extracted = MotionPhotoHelper.extractVideoUri(
                context = activity.applicationContext,
                id = id,
                uri = Uri.parse(uriStr),
                path = path,
                fileSize = fileSize,
                isLivePhoto = isLive,
                livePhotoVideoUri = liveVideoUri
            )
            withContext(Dispatchers.Main) {
                result.success(extracted)
            }
        }
    }

    private fun handleResolvePlayableVideoUri(call: MethodCall, result: MethodChannel.Result) {
        val rawUri = call.argument<String>("uri").orEmpty()
        if (rawUri.isEmpty()) {
            result.success(null)
            return
        }
        if (rawUri.startsWith("/") && File(rawUri).exists()) {
            result.success(Uri.fromFile(File(rawUri)).toString())
            return
        }
        result.success(rawUri)
    }

    private fun getPathFromUri(uri: Uri): String? {
        return try {
            activity.contentResolver.query(
                uri,
                arrayOf(MediaStore.Images.Media.DATA),
                null,
                null,
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndexOrThrow(MediaStore.Images.Media.DATA)
                    cursor.getString(idx)
                } else {
                    null
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "解析绝对路径失败: ${e.message}")
            null
        }
    }

    private fun scanFiles(vararg paths: String) {
        MediaScannerConnection.scanFile(activity.applicationContext, paths, null, null)
    }

    private fun formatShutterSpeed(shutter: String): String {
        if (shutter == "--") return "--"
        val value = shutter.toDoubleOrNull() ?: return shutter
        return if (value < 1.0 && value > 0) {
            "1/${(1.0 / value).roundToInt()}s"
        } else {
            val text = if (value % 1.0 == 0.0) value.toInt().toString() else value.toString()
            "${text}s"
        }
    }

    private fun formatFocalLength(rawFocalLength: String): String {
        if (rawFocalLength == "--") return "--"
        if (rawFocalLength.contains("/")) {
            val parts = rawFocalLength.split("/")
            if (parts.size == 2) {
                val num = parts[0].toDoubleOrNull() ?: 0.0
                val den = parts[1].toDoubleOrNull() ?: 1.0
                if (den != 0.0) {
                    return "${(num / den).toInt()}mm"
                }
            }
            return rawFocalLength
        }
        val numVal = rawFocalLength.toDoubleOrNull()
        return if (numVal != null) "${numVal.toInt()}mm" else "${rawFocalLength}mm"
    }

    companion object {
        const val CHANNEL_NAME = "com.jian.relive/media_library"
        const val MOTION_EVENT_CHANNEL_NAME = "com.jian.relive/media_library/motion_events"
        private const val TAG = "MediaLibraryBridge"
        private const val REQUEST_CODE_MEDIA_CONFIRM = 9103
    }
}
