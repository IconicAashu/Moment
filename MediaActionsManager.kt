package com.moment.moment

import android.app.Activity
import android.app.RecoverableSecurityException
import android.app.WallpaperManager
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.content.IntentSender
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.provider.MediaStore
import androidx.exifinterface.media.ExifInterface
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.UUID

/**
 * Handles scoped-storage MediaStore actions (Share, Rename, Copy, Move, Wallpaper,
 * EXIF Info, Trash/Recently Deleted, and Permanent Delete with RecoverableSecurityException).
 */
class MediaActionsManager(
    private val activity: Activity,
    private val onPendingIntentSender: (IntentSender, MethodChannel.Result, () -> Any?) -> Unit
) {
    private val trashDir: File
        get() = File(activity.filesDir, "trash").apply { if (!exists()) mkdirs() }

    private val trashIndexFile: File
        get() = File(trashDir, "trash_index.json")

    fun shareMedia(contentUriStr: String, mimeType: String): Boolean {
        val uri = Uri.parse(contentUriStr)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = mimeType.ifEmpty { "*/*" }
            putExtra(Intent.EXTRA_STREAM, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        val chooser = Intent.createChooser(intent, "Share via")
        activity.startActivity(chooser)
        return true
    }

    fun shareMultipleMedia(contentUriStrings: List<String>, mimeType: String): Boolean {
        if (contentUriStrings.isEmpty()) return false
        if (contentUriStrings.size == 1) {
            return shareMedia(contentUriStrings.first(), mimeType)
        }
        val uris = ArrayList(contentUriStrings.map { Uri.parse(it) })
        val intent = Intent(Intent.ACTION_SEND_MULTIPLE).apply {
            type = mimeType.ifEmpty { "*/*" }
            putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        val chooser = Intent.createChooser(intent, "Share ${uris.size} items")
        activity.startActivity(chooser)
        return true
    }

    fun setAsWallpaper(contentUriStr: String): Boolean {
        val uri = Uri.parse(contentUriStr)
        return try {
            val wm = WallpaperManager.getInstance(activity)
            val intent = wm.getCropAndSetWallpaperIntent(uri)
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            try {
                activity.contentResolver.openInputStream(uri)?.use { stream ->
                    WallpaperManager.getInstance(activity).setStream(stream)
                }
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    fun getMediaInfo(contentUriStr: String): Map<String, Any?> {
        val uri = Uri.parse(contentUriStr)
        var latitude: Double? = null
        var longitude: Double? = null
        var cameraModel: String? = null
        var dateTimeOriginal: String? = null
        var dateCreatedSec: Long = 0L
        var dateModifiedSec: Long = 0L

        activity.contentResolver.query(
            uri,
            arrayOf(
                MediaStore.MediaColumns.DATE_ADDED,
                MediaStore.MediaColumns.DATE_MODIFIED
            ),
            null,
            null,
            null
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                val addedCol = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_ADDED)
                val modCol = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_MODIFIED)
                if (addedCol >= 0) dateCreatedSec = cursor.getLong(addedCol)
                if (modCol >= 0) dateModifiedSec = cursor.getLong(modCol)
            }
        }

        try {
            activity.contentResolver.openInputStream(uri)?.use { input ->
                val exif = ExifInterface(input)
                val latLong = FloatArray(2)
                if (exif.getLatLong(latLong)) {
                    latitude = latLong[0].toDouble()
                    longitude = latLong[1].toDouble()
                }
                val make = exif.getAttribute(ExifInterface.TAG_MAKE)?.trim()
                val model = exif.getAttribute(ExifInterface.TAG_MODEL)?.trim()
                cameraModel = listOfNotNull(make, model)
                    .filter { it.isNotEmpty() }
                    .joinToString(" ")
                    .ifEmpty { null }
                dateTimeOriginal = exif.getAttribute(ExifInterface.TAG_DATETIME_ORIGINAL)
            }
        } catch (_: Exception) {
        }

        return mapOf(
            "latitude" to latitude,
            "longitude" to longitude,
            "cameraModel" to cameraModel,
            "dateTimeOriginal" to dateTimeOriginal,
            "dateCreatedMs" to dateCreatedSec * 1000L,
            "dateModifiedMs" to dateModifiedSec * 1000L
        )
    }

    fun copyMedia(
        contentUriStr: String,
        targetAlbumName: String,
        displayName: String,
        mimeType: String,
        isVideo: Boolean
    ): String? {
        val srcUri = Uri.parse(contentUriStr)
        val collection = if (isVideo) {
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }
        val baseDir = if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$baseDir/$targetAlbumName")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }

        val destUri = activity.contentResolver.insert(collection, values) ?: return null
        return try {
            activity.contentResolver.openInputStream(srcUri)?.use { input ->
                activity.contentResolver.openOutputStream(destUri)?.use { output ->
                    input.copyTo(output)
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val done = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
                activity.contentResolver.update(destUri, done, null, null)
            }
            destUri.toString()
        } catch (_: Exception) {
            activity.contentResolver.delete(destUri, null, null)
            null
        }
    }

    fun moveMedia(
        contentUriStr: String,
        targetAlbumName: String,
        displayName: String,
        mimeType: String,
        isVideo: Boolean,
        result: MethodChannel.Result
    ) {
        val srcUri = Uri.parse(contentUriStr)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val baseDir = if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$baseDir/$targetAlbumName")
            }
            try {
                val updated = activity.contentResolver.update(srcUri, values, null, null)
                if (updated > 0) {
                    result.success(true)
                    return
                }
            } catch (e: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val pendingIntent = MediaStore.createWriteRequest(
                        activity.contentResolver,
                        listOf(srcUri)
                    )
                    onPendingIntentSender(pendingIntent.intentSender, result) {
                        activity.contentResolver.update(srcUri, values, null, null) > 0
                    }
                    return
                } else if (e is RecoverableSecurityException) {
                    onPendingIntentSender(e.userAction.actionIntent.intentSender, result) {
                        activity.contentResolver.update(srcUri, values, null, null) > 0
                    }
                    return
                }
            }
        }
        // Fallback: copy + delete
        val copied = copyMedia(contentUriStr, targetAlbumName, displayName, mimeType, isVideo)
        if (copied != null) {
            deletePermanently(listOf(contentUriStr), result)
        } else {
            result.success(false)
        }
    }

    private data class PendingMoveEntry(
        val uriStr: String,
        val uri: Uri,
        val values: ContentValues
    )

    fun moveMultipleMedia(
        items: List<Map<String, Any?>>,
        targetAlbumName: String,
        result: MethodChannel.Result
    ) {
        if (items.isEmpty()) {
            result.success(
                mapOf(
                    "movedCount" to 0,
                    "failedUris" to emptyList<String>(),
                    "cancelled" to false
                )
            )
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            var movedCount = 0
            val failedUris = mutableListOf<String>()
            val needsWrite = mutableListOf<PendingMoveEntry>()

            for (raw in items) {
                val uriStr = raw["contentUri"] as? String ?: continue
                val isVideo = raw["isVideo"] as? Boolean ?: false
                val srcUri = Uri.parse(uriStr)
                val baseDir =
                    if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.RELATIVE_PATH, "$baseDir/$targetAlbumName")
                }

                try {
                    val updated = activity.contentResolver.update(srcUri, values, null, null)
                    if (updated > 0) {
                        movedCount++
                    } else {
                        failedUris.add(uriStr)
                    }
                } catch (e: SecurityException) {
                    needsWrite.add(PendingMoveEntry(uriStr, srcUri, values))
                } catch (_: Exception) {
                    failedUris.add(uriStr)
                }
            }

            if (needsWrite.isEmpty()) {
                result.success(
                    mapOf(
                        "movedCount" to movedCount,
                        "failedUris" to failedUris,
                        "cancelled" to false
                    )
                )
                return
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                try {
                    val pendingIntent = MediaStore.createWriteRequest(
                        activity.contentResolver,
                        needsWrite.map { it.uri }
                    )
                    onPendingIntentSender(pendingIntent.intentSender, result) {
                        var batchMoved = movedCount
                        val batchFailed = failedUris.toMutableList()
                        for (entry in needsWrite) {
                            try {
                                val updated = activity.contentResolver.update(
                                    entry.uri,
                                    entry.values,
                                    null,
                                    null
                                )
                                if (updated > 0) {
                                    batchMoved++
                                } else {
                                    batchFailed.add(entry.uriStr)
                                }
                            } catch (_: Exception) {
                                batchFailed.add(entry.uriStr)
                            }
                        }
                        mapOf(
                            "movedCount" to batchMoved,
                            "failedUris" to batchFailed,
                            "cancelled" to false
                        )
                    }
                    return
                } catch (_: Exception) {
                    failedUris.addAll(needsWrite.map { it.uriStr })
                    result.success(
                        mapOf(
                            "movedCount" to movedCount,
                            "failedUris" to failedUris,
                            "cancelled" to false
                        )
                    )
                    return
                }
            }

            // Android 10 (API 29) lacks MediaStore.createWriteRequest for batch URIs:
            // avoid looping repeated system dialogs; report remaining items safely.
            failedUris.addAll(needsWrite.map { it.uriStr })
            result.success(
                mapOf(
                    "movedCount" to movedCount,
                    "failedUris" to failedUris,
                    "cancelled" to false
                )
            )
            return
        }

        // Pre-Q fallback
        var movedCount = 0
        val failedUris = mutableListOf<String>()
        for (raw in items) {
            val uriStr = raw["contentUri"] as? String ?: continue
            val name = raw["displayName"] as? String ?: "moved.jpg"
            val mime = raw["mimeType"] as? String ?: "image/jpeg"
            val isVideo = raw["isVideo"] as? Boolean ?: false
            val copied = copyMedia(uriStr, targetAlbumName, name, mime, isVideo)
            if (copied != null) {
                try {
                    val deleted = activity.contentResolver.delete(Uri.parse(uriStr), null, null)
                    if (deleted > 0) movedCount++ else failedUris.add(uriStr)
                } catch (_: Exception) {
                    failedUris.add(uriStr)
                }
            } else {
                failedUris.add(uriStr)
            }
        }
        result.success(
            mapOf(
                "movedCount" to movedCount,
                "failedUris" to failedUris,
                "cancelled" to false
            )
        )
    }

    fun renameMedia(
        contentUriStr: String,
        newName: String,
        result: MethodChannel.Result
    ) {
        val uri = Uri.parse(contentUriStr)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, newName)
        }
        try {
            val updated = activity.contentResolver.update(uri, values, null, null)
            result.success(updated > 0)
        } catch (e: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val pending = MediaStore.createWriteRequest(activity.contentResolver, listOf(uri))
                onPendingIntentSender(pending.intentSender, result) {
                    activity.contentResolver.update(uri, values, null, null) > 0
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                e is RecoverableSecurityException
            ) {
                onPendingIntentSender(e.userAction.actionIntent.intentSender, result) {
                    activity.contentResolver.update(uri, values, null, null) > 0
                }
            } else {
                result.success(false)
            }
        }
    }

    fun moveToTrash(
        contentUriStrings: List<String>,
        result: MethodChannel.Result
    ) {
        val uris = contentUriStrings.map { Uri.parse(it) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val pending = MediaStore.createTrashRequest(activity.contentResolver, uris, true)
            onPendingIntentSender(pending.intentSender, result) { true }
            return
        }

        // Android 10 (API 29): stage copy in app-private trash and delete original
        if (uris.size == 1) {
            val uri = uris.first()
            val trashId = backupToAppTrash(uri)
            try {
                val deleted = activity.contentResolver.delete(uri, null, null)
                result.success(deleted > 0)
            } catch (e: SecurityException) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                    e is RecoverableSecurityException
                ) {
                    onPendingIntentSender(e.userAction.actionIntent.intentSender, result) {
                        activity.contentResolver.delete(uri, null, null) > 0
                    }
                } else {
                    if (trashId != null) removeAppTrashEntry(trashId)
                    result.success(false)
                }
            }
        } else {
            result.success(false)
        }
    }

    fun queryTrashedMedia(): List<Map<String, Any?>> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val results = mutableListOf<Map<String, Any?>>()
            val uri = MediaStore.Files.getContentUri("external")
            val queryArgs = Bundle().apply {
                putInt(MediaStore.QUERY_ARG_MATCH_TRASHED, MediaStore.MATCH_ONLY)
                putString(
                    android.content.ContentResolver.QUERY_ARG_SQL_SELECTION,
                    "${MediaStore.Files.FileColumns.MEDIA_TYPE}=? OR ${MediaStore.Files.FileColumns.MEDIA_TYPE}=?"
                )
                putStringArray(
                    android.content.ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS,
                    arrayOf(
                        MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE.toString(),
                        MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO.toString()
                    )
                )
            }
            val projection = arrayOf(
                MediaStore.Files.FileColumns._ID,
                MediaStore.Files.FileColumns.MEDIA_TYPE,
                MediaStore.Files.FileColumns.DISPLAY_NAME,
                MediaStore.Files.FileColumns.MIME_TYPE,
                MediaStore.Files.FileColumns.DATE_MODIFIED,
                MediaStore.MediaColumns.SIZE,
                MediaStore.MediaColumns.WIDTH,
                MediaStore.MediaColumns.HEIGHT,
                MediaStore.MediaColumns.DURATION
            )
            activity.contentResolver.query(uri, projection, queryArgs, null)?.use { cursor ->
                val idCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
                val typeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MEDIA_TYPE)
                val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DISPLAY_NAME)
                val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)
                val modCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_MODIFIED)
                val sizeCol = cursor.getColumnIndex(MediaStore.MediaColumns.SIZE)
                val widthCol = cursor.getColumnIndex(MediaStore.MediaColumns.WIDTH)
                val heightCol = cursor.getColumnIndex(MediaStore.MediaColumns.HEIGHT)
                val durCol = cursor.getColumnIndex(MediaStore.MediaColumns.DURATION)

                while (cursor.moveToNext()) {
                    val id = cursor.getLong(idCol)
                    val isVideo = cursor.getInt(typeCol) == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO
                    val itemUri = if (isVideo) {
                        ContentUris.withAppendedId(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, id)
                    } else {
                        ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
                    }
                    results.add(
                        mapOf(
                            "id" to id,
                            "contentUri" to itemUri.toString(),
                            "displayName" to (cursor.getString(nameCol) ?: "Trashed"),
                            "mimeType" to (cursor.getString(mimeCol) ?: ""),
                            "isVideo" to isVideo,
                            "dateModifiedSec" to cursor.getLong(modCol),
                            "sizeBytes" to (if (sizeCol >= 0) cursor.getLong(sizeCol) else 0L),
                            "width" to (if (widthCol >= 0) cursor.getInt(widthCol) else 0),
                            "height" to (if (heightCol >= 0) cursor.getInt(heightCol) else 0),
                            "durationMs" to (if (durCol >= 0 && isVideo) cursor.getLong(durCol) else 0L)
                        )
                    )
                }
            }
            return results
        }

        // Android 10 (API 29) app-private trash
        val array = readAppTrashIndex()
        val list = mutableListOf<Map<String, Any?>>()
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            list.add(
                mapOf(
                    "id" to i.toLong(),
                    "contentUri" to "app_trash://${obj.getString("trashId")}",
                    "displayName" to obj.getString("displayName"),
                    "mimeType" to obj.optString("mimeType", "image/jpeg"),
                    "isVideo" to obj.optBoolean("isVideo", false),
                    "dateModifiedSec" to obj.optLong("deletedAtSec", 0L),
                    "sizeBytes" to obj.optLong("sizeBytes", 0L),
                    "width" to 0,
                    "height" to 0,
                    "durationMs" to 0L
                )
            )
        }
        return list
    }

    fun restoreFromTrash(contentUriStrings: List<String>, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val uris = contentUriStrings.map { Uri.parse(it) }
            val pending = MediaStore.createTrashRequest(activity.contentResolver, uris, false)
            onPendingIntentSender(pending.intentSender, result) { true }
            return
        }
        var restoredAll = true
        for (uriStr in contentUriStrings) {
            if (uriStr.startsWith("app_trash://")) {
                val trashId = uriStr.removePrefix("app_trash://")
                if (!restoreAppTrashEntry(trashId)) restoredAll = false
            }
        }
        result.success(restoredAll)
    }

    fun deletePermanently(contentUriStrings: List<String>, result: MethodChannel.Result) {
        val mediaUris = contentUriStrings
            .filter { !it.startsWith("app_trash://") }
            .map { Uri.parse(it) }

        for (uriStr in contentUriStrings.filter { it.startsWith("app_trash://") }) {
            removeAppTrashEntry(uriStr.removePrefix("app_trash://"))
        }

        if (mediaUris.isEmpty()) {
            result.success(true)
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val pending = MediaStore.createDeleteRequest(activity.contentResolver, mediaUris)
            onPendingIntentSender(pending.intentSender, result) { true }
            return
        }

        val uri = mediaUris.first()
        try {
            val deleted = activity.contentResolver.delete(uri, null, null)
            result.success(deleted > 0)
        } catch (e: SecurityException) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q &&
                e is RecoverableSecurityException
            ) {
                onPendingIntentSender(e.userAction.actionIntent.intentSender, result) {
                    activity.contentResolver.delete(uri, null, null) > 0
                }
            } else {
                result.success(false)
            }
        }
    }

    private fun backupToAppTrash(uri: Uri): String? {
        return try {
            var displayName = "media_${System.currentTimeMillis()}"
            var mimeType = "image/jpeg"
            var isVideo = false
            activity.contentResolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns.DISPLAY_NAME, MediaStore.MediaColumns.MIME_TYPE),
                null,
                null,
                null
            )?.use { c ->
                if (c.moveToFirst()) {
                    displayName = c.getString(0) ?: displayName
                    mimeType = c.getString(1) ?: mimeType
                    isVideo = mimeType.startsWith("video/")
                }
            }
            val trashId = UUID.randomUUID().toString()
            val outFile = File(trashDir, "$trashId.bin")
            var size = 0L
            activity.contentResolver.openInputStream(uri)?.use { input ->
                FileOutputStream(outFile).use { output ->
                    size = input.copyTo(output)
                }
            }
            val array = readAppTrashIndex()
            array.put(
                JSONObject().apply {
                    put("trashId", trashId)
                    put("displayName", displayName)
                    put("mimeType", mimeType)
                    put("isVideo", isVideo)
                    put("sizeBytes", size)
                    put("deletedAtSec", System.currentTimeMillis() / 1000L)
                }
            )
            trashIndexFile.writeText(array.toString())
            trashId
        } catch (_: Exception) {
            null
        }
    }

    private fun restoreAppTrashEntry(trashId: String): Boolean {
        val array = readAppTrashIndex()
        var target: JSONObject? = null
        val remaining = JSONArray()
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            if (obj.getString("trashId") == trashId) {
                target = obj
            } else {
                remaining.put(obj)
            }
        }
        val entry = target ?: return false
        val binFile = File(trashDir, "$trashId.bin")
        if (!binFile.exists()) return false

        val isVideo = entry.optBoolean("isVideo", false)
        val collection = if (isVideo) {
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }
        val baseDir = if (isVideo) Environment.DIRECTORY_MOVIES else Environment.DIRECTORY_PICTURES
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, entry.getString("displayName"))
            put(MediaStore.MediaColumns.MIME_TYPE, entry.optString("mimeType", "image/jpeg"))
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$baseDir/MOMENT Restored")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }
        val destUri = activity.contentResolver.insert(collection, values) ?: return false
        return try {
            activity.contentResolver.openOutputStream(destUri)?.use { out ->
                FileInputStream(binFile).use { it.copyTo(out) }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                activity.contentResolver.update(
                    destUri,
                    ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) },
                    null,
                    null
                )
            }
            binFile.delete()
            trashIndexFile.writeText(remaining.toString())
            true
        } catch (_: Exception) {
            activity.contentResolver.delete(destUri, null, null)
            false
        }
    }

    private fun removeAppTrashEntry(trashId: String) {
        val array = readAppTrashIndex()
        val remaining = JSONArray()
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            if (obj.getString("trashId") != trashId) {
                remaining.put(obj)
            }
        }
        File(trashDir, "$trashId.bin").delete()
        trashIndexFile.writeText(remaining.toString())
    }

    private fun readAppTrashIndex(): JSONArray {
        if (!trashIndexFile.exists()) return JSONArray()
        return try {
            JSONArray(trashIndexFile.readText())
        } catch (_: Exception) {
            JSONArray()
        }
    }
}
