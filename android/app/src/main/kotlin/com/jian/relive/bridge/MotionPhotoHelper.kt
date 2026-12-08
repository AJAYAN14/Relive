package com.jian.relive.bridge

import android.content.Context
import android.net.Uri
import android.util.Log
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.charset.StandardCharsets
import java.util.concurrent.ConcurrentHashMap

/**
 * 原生实况照片与动态照片解析及视频流按需提取工具。
 */
object MotionPhotoHelper {
    private const val TAG = "MotionPhotoHelper"
    private const val HEADER_SCAN_SIZE = 262144
    private const val CHUNK_SIZE = 65536
    const val MIN_SCAN_SIZE = 500 * 1024L

    private const val PREFS_NAME = "motion_photo_cache"
    private const val KEY_LIVE_IDS = "live_photo_ids"
    private const val KEY_SCANNED_IDS = "scanned_photo_ids"
    private const val KEY_OFFSETS = "video_offsets"

    private val motionPhotoStatusCache = ConcurrentHashMap<Long, Boolean>()
    private val videoOffsetCache = ConcurrentHashMap<Long, Long>()

    @Volatile
    private var isCacheLoaded = false

    fun initCache(context: Context) {
        if (isCacheLoaded) return
        synchronized(this) {
            if (isCacheLoaded) return
            try {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val liveSet = prefs.getStringSet(KEY_LIVE_IDS, null)
                val scannedSet = prefs.getStringSet(KEY_SCANNED_IDS, null)

                scannedSet?.forEach { idStr ->
                    idStr.toLongOrNull()?.let { id ->
                        motionPhotoStatusCache[id] = false
                    }
                }
                liveSet?.forEach { idStr ->
                    idStr.toLongOrNull()?.let { id ->
                        motionPhotoStatusCache[id] = true
                    }
                }

                val offsetsString = prefs.getString(KEY_OFFSETS, null)
                if (!offsetsString.isNullOrEmpty()) {
                    offsetsString.split(";").forEach { pair ->
                        val parts = pair.split(":")
                        if (parts.size == 2) {
                            val id = parts[0].toLongOrNull()
                            val offset = parts[1].toLongOrNull()
                            if (id != null && offset != null) {
                                videoOffsetCache[id] = offset
                            }
                        }
                    }
                }
                isCacheLoaded = true
            } catch (e: Exception) {
                Log.w(TAG, "加载动态照片索引缓存失败: ${e.message}")
            }
        }
    }

    fun isKnownMotionPhoto(id: Long): Boolean? = motionPhotoStatusCache[id]

    fun persistCache(context: Context) {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val liveSet = HashSet<String>()
            val scannedSet = HashSet<String>()
            val offsetBuilder = StringBuilder()

            motionPhotoStatusCache.forEach { (id, isLive) ->
                val idStr = id.toString()
                if (isLive) {
                    liveSet.add(idStr)
                    videoOffsetCache[id]?.let { offset ->
                        if (offsetBuilder.isNotEmpty()) offsetBuilder.append(";")
                        offsetBuilder.append(id).append(":").append(offset)
                    }
                } else {
                    scannedSet.add(idStr)
                }
            }

            prefs.edit()
                .putStringSet(KEY_LIVE_IDS, liveSet)
                .putStringSet(KEY_SCANNED_IDS, scannedSet)
                .putString(KEY_OFFSETS, offsetBuilder.toString())
                .apply()
        } catch (e: Exception) {
            Log.w(TAG, "保存动态照片索引缓存失败: ${e.message}")
        }
    }

    fun isMotionPhoto(
        context: Context,
        id: Long,
        uri: Uri,
        path: String?,
        fileSize: Long
    ): Boolean {
        motionPhotoStatusCache[id]?.let { return it }

        if (fileSize < MIN_SCAN_SIZE) {
            motionPhotoStatusCache[id] = false
            return false
        }

        if (!path.isNullOrBlank()) {
            val lower = path.lowercase()
            if (!lower.endsWith(".jpg") && !lower.endsWith(".jpeg") &&
                !lower.endsWith(".heic") && !lower.endsWith(".heif")
            ) {
                motionPhotoStatusCache[id] = false
                return false
            }
        }

        try {
            val headerBytes = readHeaderBytes(context, uri, path, HEADER_SCAN_SIZE)
            if (headerBytes == null || headerBytes.isEmpty()) {
                motionPhotoStatusCache[id] = false
                return false
            }

            var xmpString = String(headerBytes, StandardCharsets.ISO_8859_1)
            var hasXmpMarker = xmpString.contains("MotionPhoto", ignoreCase = true) ||
                xmpString.contains("MicroVideo", ignoreCase = true)
            if (!hasXmpMarker && fileSize > HEADER_SCAN_SIZE) {
                val tailBytes = readTailBytes(context, uri, path, fileSize, TAIL_SCAN_SIZE)
                if (tailBytes != null && tailBytes.isNotEmpty()) {
                    val tailString = String(tailBytes, StandardCharsets.ISO_8859_1)
                    if (tailString.contains("MotionPhoto", ignoreCase = true) ||
                        tailString.contains("MicroVideo", ignoreCase = true)
                    ) {
                        xmpString = tailString
                        hasXmpMarker = true
                    }
                }
            }
            if (!hasXmpMarker) {
                motionPhotoStatusCache[id] = false
                return false
            }

            val offsetFromXmp = parseOffsetFromXmp(context, uri, path, xmpString, fileSize)
            val isMotion = if (offsetFromXmp > 0 && offsetFromXmp < fileSize) {
                videoOffsetCache[id] = offsetFromXmp
                true
            } else {
                val fallbackOffset = searchFtypOffsetChunked(context, uri, path, fileSize)
                if (fallbackOffset > 0) {
                    videoOffsetCache[id] = fallbackOffset
                    true
                } else {
                    false
                }
            }

            motionPhotoStatusCache[id] = isMotion
            return isMotion
        } catch (e: Exception) {
            Log.w(TAG, "识别动态照片失败: id=$id, ${e.message}")
            motionPhotoStatusCache[id] = false
            return false
        }
    }

    fun extractVideoUri(
        context: Context,
        id: Long,
        uri: Uri,
        path: String?,
        fileSize: Long,
        isLivePhoto: Boolean,
        livePhotoVideoUri: String?
    ): String? {
        if (!livePhotoVideoUri.isNullOrEmpty()) {
            return livePhotoVideoUri
        }
        if (!isLivePhoto) {
            return null
        }

        val cacheDir = File(context.cacheDir, "motion_videos").apply {
            if (!exists()) mkdirs()
        }
        val targetFile = File(cacheDir, "live_$id.mp4")
        if (targetFile.exists() && targetFile.length() > 1024) {
            return Uri.fromFile(targetFile).toString()
        }

        var offset = videoOffsetCache[id]
        if (offset == null || offset <= 0) {
            val headerBytes = readHeaderBytes(context, uri, path, HEADER_SCAN_SIZE)
            if (headerBytes != null) {
                val xmpString = String(headerBytes, StandardCharsets.ISO_8859_1)
                offset = parseOffsetFromXmp(context, uri, path, xmpString, fileSize)
            }
            if (offset == null || offset <= 0) {
                offset = searchFtypOffsetChunked(context, uri, path, fileSize)
            }
            if (offset > 0) {
                videoOffsetCache[id] = offset
            }
        }

        if (offset <= 0 || offset >= fileSize) {
            Log.e(TAG, "无法提取实况视频，无效偏移量: offset=$offset, id=$id")
            return null
        }

        val tempFile = File(cacheDir, "live_$id.tmp")
        return try {
            val buffer = ByteArray(CHUNK_SIZE)
            if (!path.isNullOrBlank() && File(path).canRead()) {
                RandomAccessFile(path, "r").use { raf ->
                    raf.seek(offset)
                    FileOutputStream(tempFile).use { fos ->
                        var r: Int
                        while (raf.read(buffer).also { r = it } != -1) {
                            fos.write(buffer, 0, r)
                        }
                    }
                }
            } else {
                context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { pfd ->
                    FileInputStream(pfd.fileDescriptor).use { fis ->
                        fis.channel.position(offset)
                        FileOutputStream(tempFile).use { fos ->
                            var r: Int
                            while (fis.read(buffer).also { r = it } != -1) {
                                fos.write(buffer, 0, r)
                            }
                        }
                    }
                }
            }

            if (tempFile.exists() && tempFile.length() > 1024) {
                if (targetFile.exists()) targetFile.delete()
                if (tempFile.renameTo(targetFile)) {
                    Uri.fromFile(targetFile).toString()
                } else {
                    null
                }
            } else {
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "提取实况视频流失败: id=$id", e)
            null
        } finally {
            if (tempFile.exists()) {
                tempFile.delete()
            }
        }
    }

    private fun parseOffsetFromXmp(
        context: Context,
        uri: Uri,
        path: String?,
        xmpString: String,
        fileSize: Long
    ): Long {
        val microVideoRegex = Regex("""MicroVideoOffset(?:=['"]|>)\s*(\d+)""", RegexOption.IGNORE_CASE)
        val matchMicro = microVideoRegex.findAll(xmpString).lastOrNull()
        if (matchMicro != null) {
            val length = matchMicro.groupValues[1].toLongOrNull()
            if (length != null && length in 10000 until fileSize) {
                val candidate = fileSize - length
                if (hasFtypHeaderAt(context, uri, path, candidate, fileSize)) {
                    return candidate
                }
            }
        }

        val itemLengthRegex = Regex("""Item:Length(?:=['"]|>)\s*(\d+)""", RegexOption.IGNORE_CASE)
        val itemMatches = itemLengthRegex.findAll(xmpString).toList()
        for (match in itemMatches.asReversed()) {
            val length = match.groupValues[1].toLongOrNull()
            if (length != null && length in 10000 until fileSize) {
                val candidate = fileSize - length
                if (hasFtypHeaderAt(context, uri, path, candidate, fileSize)) {
                    return candidate
                }
            }
        }
        return -1L
    }

    private fun hasFtypHeaderAt(
        context: Context,
        uri: Uri,
        path: String?,
        offset: Long,
        fileSize: Long
    ): Boolean {
        if (offset < 0 || offset + 8 > fileSize) return false
        val header = ByteArray(8)
        return try {
            val read = if (path != null && File(path).canRead()) {
                RandomAccessFile(path, "r").use { raf ->
                    raf.seek(offset)
                    raf.read(header)
                }
            } else {
                context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { pfd ->
                    FileInputStream(pfd.fileDescriptor).use { fis ->
                        fis.channel.position(offset)
                        fis.read(header)
                    }
                } ?: 0
            }
            read == 8 &&
                header[4] == 'f'.code.toByte() &&
                header[5] == 't'.code.toByte() &&
                header[6] == 'y'.code.toByte() &&
                header[7] == 'p'.code.toByte()
        } catch (e: Exception) {
            false
        }
    }

    private fun searchFtypOffsetChunked(
        context: Context,
        uri: Uri,
        path: String?,
        fileSize: Long
    ): Long {
        try {
            val scanStart = (fileSize - 35 * 1024 * 1024L).coerceAtLeast(64 * 1024L)
            val buffer = ByteArray(CHUNK_SIZE + 4)

            if (path != null && File(path).canRead()) {
                RandomAccessFile(path, "r").use { raf ->
                    var currentPos = scanStart
                    while (currentPos < fileSize) {
                        raf.seek(currentPos)
                        val readBytes = raf.read(buffer, 0, CHUNK_SIZE + 4)
                        if (readBytes < 8) break

                        val foundIndex = findFtypInBuffer(buffer, readBytes)
                        if (foundIndex != -1) {
                            val absoluteVideoStart = currentPos + foundIndex - 4
                            if (absoluteVideoStart in 0 until fileSize) {
                                return absoluteVideoStart
                            }
                        }
                        currentPos += CHUNK_SIZE
                    }
                }
            } else {
                context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { pfd ->
                    FileInputStream(pfd.fileDescriptor).use { fis ->
                        var currentPos = scanStart
                        while (currentPos < fileSize) {
                            fis.channel.position(currentPos)
                            val readBytes = fis.read(buffer, 0, CHUNK_SIZE + 4)
                            if (readBytes < 8) break

                            val foundIndex = findFtypInBuffer(buffer, readBytes)
                            if (foundIndex != -1) {
                                val absoluteVideoStart = currentPos + foundIndex - 4
                                if (absoluteVideoStart in 0 until fileSize) {
                                    return absoluteVideoStart
                                }
                            }
                            currentPos += CHUNK_SIZE
                        }
                    }
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "分块检索 ftyp 偏移失败: ${e.message}")
        }
        return -1L
    }

    private fun findFtypInBuffer(buffer: ByteArray, length: Int): Int {
        for (i in 4 until length - 3) {
            if (buffer[i] == 'f'.code.toByte() &&
                buffer[i + 1] == 't'.code.toByte() &&
                buffer[i + 2] == 'y'.code.toByte() &&
                buffer[i + 3] == 'p'.code.toByte()
            ) {
                return i
            }
        }
        return -1
    }

    private fun readHeaderBytes(context: Context, uri: Uri, path: String?, size: Int): ByteArray? {
        try {
            val buffer = ByteArray(size)
            var totalRead = 0
            if (path != null && File(path).canRead()) {
                RandomAccessFile(path, "r").use { raf ->
                    while (totalRead < size) {
                        val r = raf.read(buffer, totalRead, size - totalRead)
                        if (r <= 0) break
                        totalRead += r
                    }
                }
            } else {
                context.contentResolver.openInputStream(uri)?.use { stream ->
                    while (totalRead < size) {
                        val r = stream.read(buffer, totalRead, size - totalRead)
                        if (r <= 0) break
                        totalRead += r
                    }
                }
            }
            if (totalRead > 0) {
                return if (totalRead == size) buffer else buffer.copyOf(totalRead)
            }
        } catch (e: Exception) {
            Log.w(TAG, "读取文件头部字节失败: ${e.message}")
        }
        return null
    }

    private fun readTailBytes(
        context: Context,
        uri: Uri,
        path: String?,
        fileSize: Long,
        tailSize: Int
    ): ByteArray? {
        val startOffset = (fileSize - tailSize).coerceAtLeast(0L)
        val lengthToRead = (fileSize - startOffset).toInt()
        if (lengthToRead <= 0) return null
        return try {
            val buffer = ByteArray(lengthToRead)
            var totalRead = 0
            if (!path.isNullOrBlank() && File(path).canRead()) {
                RandomAccessFile(path, "r").use { raf ->
                    raf.seek(startOffset)
                    while (totalRead < lengthToRead) {
                        val r = raf.read(buffer, totalRead, lengthToRead - totalRead)
                        if (r <= 0) break
                        totalRead += r
                    }
                }
            } else {
                context.contentResolver.openAssetFileDescriptor(uri, "r")?.use { pfd ->
                    FileInputStream(pfd.fileDescriptor).use { fis ->
                        fis.channel.position(startOffset)
                        while (totalRead < lengthToRead) {
                            val r = fis.read(buffer, totalRead, lengthToRead - totalRead)
                            if (r <= 0) break
                            totalRead += r
                        }
                    }
                }
            }
            if (totalRead > 0) {
                if (totalRead == lengthToRead) buffer else buffer.copyOf(totalRead)
            } else {
                null
            }
        } catch (e: Exception) {
            Log.w(TAG, "读取文件尾部字节失败: ${e.message}")
            null
        }
    }

    private const val TAIL_SCAN_SIZE = 65536
}
