package com.jian.relive.bridge

import android.app.Activity
import android.content.ActivityNotFoundException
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
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.atomic.AtomicInteger
import kotlin.coroutines.resume
import kotlin.math.roundToInt

/**
 * Android 15 媒体库查询、缩略图按需加载、EXIF 读取、文件批处理与系统分享桥接器。
 */
class MediaLibraryBridge(
    private val activity: Activity
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private data class PendingMoveTask(
        val targets: List<Pair<Uri, String>>,
        val result: MethodChannel.Result
    )

    private val mainHandler = Handler(Looper.getMainLooper())
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
    private var pendingIntentResult: MethodChannel.Result? = null
    private var pendingMoveTask: PendingMoveTask? = null

    @Volatile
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
        val moveTask = pendingMoveTask
        if (moveTask != null) {
            pendingMoveTask = null
            if (resultCode != Activity.RESULT_OK) {
                moveTask.result.success(false)
                return true
            }
            scope.launch {
                var allSucceeded = true
                moveTask.targets.forEach { (uri, relativePath) ->
                    try {
                        val values = ContentValues().apply {
                            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
                        }
                        val updatedRows = activity.contentResolver.update(uri, values, null, null)
                        if (updatedRows <= 0) {
                            allSucceeded = false
                        }
                    } catch (e: Exception) {
                        Log.w(TAG, "授权后更新 RELATIVE_PATH 失败: $uri, ${e.message}")
                        allSucceeded = false
                    }
                }
                withContext(Dispatchers.Main) {
                    moveTask.result.success(allSucceeded)
                }
            }
            return true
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
        pendingIntentResult = null
        pendingMoveTask = null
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
            val sink = motionEventSink
            if (sink != null) {
                sink.success(batch)
            } else {
                synchronized(pendingLiveIdsLock) {
                    pendingLivePhotoIds.addAll(batch)
                }
            }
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
        val destinationFolder = call.argument<String>("destinationFolder")?.trim().orEmpty()
        if (items.isEmpty()) {
            result.success(true)
            return
        }
        if (destinationFolder.isEmpty()) {
            result.error("invalid_args", "目标相册名称不能为空", null)
            return
        }

        scope.launch {
            try {
                val existingBucketPath = findBucketRelativePath(destinationFolder)
                val moveEntries = mutableListOf<Triple<Uri, String?, String>>()
                items.forEach { itemMap ->
                    val uriStr = itemMap["uri"] as? String ?: return@forEach
                    val type = itemMap["type"] as? String ?: "photo"
                    val targetRelativePath = resolveTargetRelativePath(
                        folder = destinationFolder,
                        isVideo = type == "video",
                        existingBucketPath = existingBucketPath
                    )
                    moveEntries.add(Triple(Uri.parse(uriStr), itemMap["path"] as? String, targetRelativePath))

                    val liveVideoUriStr = itemMap["livePhotoVideoUri"] as? String
                    if (!liveVideoUriStr.isNullOrEmpty()) {
                        moveEntries.add(Triple(Uri.parse(liveVideoUriStr), null, targetRelativePath))
                    }
                }

                val hasManageStorage = Environment.isExternalStorageManager()
                if (hasManageStorage) {
                    val pathsToScan = mutableListOf<String>()
                    var movedAny = false
                    moveEntries.forEach { (uri, fallbackPath, targetRelativePath) ->
                        val targetDir = File(
                            Environment.getExternalStorageDirectory(),
                            targetRelativePath.trimEnd('/')
                        )
                        if (!targetDir.exists()) {
                            targetDir.mkdirs()
                        }
                        val sourcePath = getPathFromUri(uri) ?: fallbackPath
                        if (!sourcePath.isNullOrEmpty()) {
                            val sourceFile = File(sourcePath)
                            if (sourceFile.exists()) {
                                val destFile = buildUniqueDestFile(targetDir, sourceFile.name)
                                if (destFile.absolutePath == sourceFile.absolutePath) {
                                    movedAny = true
                                    return@forEach
                                }
                                var moved = sourceFile.renameTo(destFile)
                                if (!moved) {
                                    sourceFile.inputStream().use { input ->
                                        destFile.outputStream().use { output ->
                                            input.copyTo(output)
                                        }
                                    }
                                    if (destFile.exists() && destFile.length() == sourceFile.length()) {
                                        sourceFile.delete()
                                        moved = true
                                    }
                                }
                                if (moved) {
                                    movedAny = true
                                    pathsToScan.add(destFile.absolutePath)
                                    pathsToScan.add(sourceFile.absolutePath)
                                }
                            }
                        }
                    }
                    if (pathsToScan.isNotEmpty()) {
                        scanFilesAndAwait(*pathsToScan.toTypedArray())
                    }
                    withContext(Dispatchers.Main) {
                        result.success(movedAny)
                    }
                    return@launch
                }

                val failedTargets = mutableListOf<Pair<Uri, String>>()
                moveEntries.forEach { (uri, _, targetRelativePath) ->
                    try {
                        val values = ContentValues().apply {
                            put(MediaStore.MediaColumns.RELATIVE_PATH, targetRelativePath)
                        }
                        val updated = activity.contentResolver.update(uri, values, null, null)
                        if (updated <= 0) {
                            failedTargets.add(uri to targetRelativePath)
                        }
                    } catch (e: Exception) {
                        Log.w(TAG, "直接更新 RELATIVE_PATH 失败，转入写授权请求: ${e.message}")
                        failedTargets.add(uri to targetRelativePath)
                    }
                }

                if (failedTargets.isEmpty()) {
                    withContext(Dispatchers.Main) {
                        result.success(true)
                    }
                } else {
                    val sender = MediaStore.createWriteRequest(
                        activity.contentResolver,
                        failedTargets.map { it.first }
                    ).intentSender
                    withContext(Dispatchers.Main) {
                        if (pendingIntentResult != null || pendingMoveTask != null) {
                            result.error("request_in_progress", "已有系统媒体确认框正在等待结果", null)
                            return@withContext
                        }
                        pendingMoveTask = PendingMoveTask(failedTargets, result)
                        try {
                            activity.startIntentSenderForResult(
                                sender,
                                REQUEST_CODE_MEDIA_CONFIRM,
                                null,
                                0,
                                0,
                                0
                            )
                        } catch (e: Exception) {
                            pendingMoveTask = null
                            result.error("intent_sender_failed", e.message ?: "唤起系统确认弹窗失败", null)
                        }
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
                if (!moveToTrash && Environment.isExternalStorageManager()) {
                    var deletedCount = 0
                    uris.forEach { uri ->
                        try {
                            deletedCount += activity.contentResolver.delete(uri, null, null)
                        } catch (e: Exception) {
                            Log.w(TAG, "删除单个 URI 失败: $uri, ${e.message}")
                        }
                    }
                    withContext(Dispatchers.Main) {
                        result.success(deletedCount > 0)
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
        if (pendingIntentResult != null || pendingMoveTask != null) {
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
        try {
            activity.startActivity(chooser)
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            Log.w(TAG, "未找到可处理系统分享的应用: ${e.message}")
            result.error("share_unavailable", "没有可用于分享的应用", null)
        }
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

    private fun findBucketRelativePath(folderName: String): String? {
        return try {
            val projection = arrayOf(MediaStore.MediaColumns.RELATIVE_PATH)
            val selection = "${MediaStore.MediaColumns.BUCKET_DISPLAY_NAME}=? AND ${MediaStore.MediaColumns.IS_TRASHED}=0"
            activity.contentResolver.query(
                MediaStore.Files.getContentUri("external"),
                projection,
                selection,
                arrayOf(folderName),
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(MediaStore.MediaColumns.RELATIVE_PATH)
                    if (idx >= 0) cursor.getString(idx) else null
                } else {
                    null
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "查询相册相对路径失败: ${e.message}")
            null
        }
    }

    private fun resolveTargetRelativePath(
        folder: String,
        isVideo: Boolean,
        existingBucketPath: String?
    ): String {
        val normalized = folder.trim().replace('\\', '/').trim('/')
        if (normalized.isEmpty()) {
            return if (isVideo) "Movies/Relive/" else "Pictures/Relive/"
        }
        val knownRoots = listOf("DCIM", "Pictures", "Movies", "Download", "Documents")
        if (knownRoots.any { root ->
                normalized.equals(root, ignoreCase = true) ||
                    normalized.startsWith("$root/", ignoreCase = true)
            }) {
            return "$normalized/"
        }
        if (!existingBucketPath.isNullOrBlank()) {
            val cleanExisting = existingBucketPath.replace('\\', '/').trim('/')
            if (cleanExisting.isNotEmpty()) {
                return "$cleanExisting/"
            }
        }
        val baseRoot = if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
        return "$baseRoot/$normalized/"
    }

    private fun buildUniqueDestFile(targetDir: File, fileName: String): File {
        var candidate = File(targetDir, fileName)
        if (!candidate.exists()) {
            return candidate
        }
        val base = fileName.substringBeforeLast('.', fileName)
        val ext = fileName.substringAfterLast('.', "")
        var index = 1
        while (candidate.exists()) {
            val nextName = if (ext.isEmpty()) "${base}_$index" else "${base}_$index.$ext"
            candidate = File(targetDir, nextName)
            index++
        }
        return candidate
    }

    private suspend fun scanFilesAndAwait(vararg paths: String) {
        if (paths.isEmpty()) return
        suspendCancellableCoroutine<Unit> { continuation ->
            val remaining = AtomicInteger(paths.size)
            MediaScannerConnection.scanFile(activity.applicationContext, paths, null) { _, _ ->
                if (remaining.decrementAndGet() <= 0 && continuation.isActive) {
                    continuation.resume(Unit)
                }
            }
        }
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
