package com.jian.relive.bridge

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Environment
import android.provider.Settings
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Android 15 媒体与文件管理权限桥接处理器。
 */
class PermissionsBridge(
    private val activity: Activity
) : MethodChannel.MethodCallHandler {

    private var pendingMediaPermResult: MethodChannel.Result? = null
    private var pendingManageStorageResult: MethodChannel.Result? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "checkPermissions" -> result.success(buildSnapshotMap())
            "requestMediaPermissions" -> requestMediaPermissions(result)
            "requestManageStorage" -> requestManageStorage(result)
            "presentLimitedLibraryPicker" -> result.success(null)
            "openUrl" -> openUrl(call.argument<String>("url"), result)
            else -> result.notImplemented()
        }
    }

    fun handleRequestPermissionsResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE_MEDIA_PERMS) {
            return false
        }
        val callback = pendingMediaPermResult
        pendingMediaPermResult = null
        callback?.success(buildSnapshotMap())
        return true
    }

    fun handleActivityResult(requestCode: Int): Boolean {
        if (requestCode != REQUEST_CODE_MANAGE_STORAGE) {
            return false
        }
        val callback = pendingManageStorageResult
        pendingManageStorageResult = null
        callback?.success(Environment.isExternalStorageManager())
        return true
    }

    fun dispose() {
        pendingMediaPermResult = null
        pendingManageStorageResult = null
    }

    private fun requestMediaPermissions(result: MethodChannel.Result) {
        val current = buildSnapshotMap()
        if (current["hasFullAccess"] == true) {
            result.success(current)
            return
        }
        if (pendingMediaPermResult != null) {
            result.error("request_in_progress", "已有权限请求正在进行中", null)
            return
        }
        pendingMediaPermResult = result
        activity.requestPermissions(
            arrayOf(
                Manifest.permission.READ_MEDIA_IMAGES,
                Manifest.permission.READ_MEDIA_VIDEO,
                Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED,
                Manifest.permission.ACCESS_MEDIA_LOCATION
            ),
            REQUEST_CODE_MEDIA_PERMS
        )
    }

    private fun requestManageStorage(result: MethodChannel.Result) {
        if (Environment.isExternalStorageManager()) {
            result.success(true)
            return
        }
        if (pendingManageStorageResult != null) {
            result.error("request_in_progress", "已有文件管理授权请求正在进行中", null)
            return
        }
        pendingManageStorageResult = result
        try {
            val intent = Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION).apply {
                data = Uri.parse("package:${activity.packageName}")
            }
            activity.startActivityForResult(intent, REQUEST_CODE_MANAGE_STORAGE)
        } catch (e: Exception) {
            val fallback = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION)
            try {
                activity.startActivityForResult(fallback, REQUEST_CODE_MANAGE_STORAGE)
            } catch (fallbackError: Exception) {
                pendingManageStorageResult = null
                result.error("settings_unavailable", fallbackError.message ?: "无法打开权限设置页", null)
            }
        }
    }

    private fun openUrl(url: String?, result: MethodChannel.Result) {
        if (url.isNullOrBlank()) {
            result.error("invalid_args", "缺少 url 参数", null)
            return
        }
        try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
            activity.startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("open_url_failed", e.message ?: "无法打开外部链接", null)
        }
    }

    private fun buildSnapshotMap(): Map<String, Boolean> {
        val hasImages = ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.READ_MEDIA_IMAGES
        ) == PackageManager.PERMISSION_GRANTED
        val hasVideo = ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.READ_MEDIA_VIDEO
        ) == PackageManager.PERMISSION_GRANTED
        val hasSelected = ContextCompat.checkSelfPermission(
            activity,
            Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
        ) == PackageManager.PERMISSION_GRANTED

        val hasFullAccess = hasImages && hasVideo
        val hasLimitedAccess = !hasFullAccess && hasSelected
        val hasManageStorage = Environment.isExternalStorageManager()

        return mapOf(
            "hasFullAccess" to hasFullAccess,
            "hasLimitedAccess" to hasLimitedAccess,
            "hasManageStorage" to hasManageStorage
        )
    }

    companion object {
        const val CHANNEL_NAME = "com.jian.relive/permissions"
        private const val REQUEST_CODE_MEDIA_PERMS = 9101
        private const val REQUEST_CODE_MANAGE_STORAGE = 9102
    }
}
