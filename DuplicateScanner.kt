package com.moment.moment

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Size
import org.json.JSONObject
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Multi-stage offline duplicate media scanner:
 * - Streaming SHA-256 for exact byte-level duplicates (images & videos).
 * - 64-bit perceptual difference hash (dHash) for visually similar / resized / compressed images.
 * - Disk-cached hash index keyed by contentUri + dateModifiedSec + sizeBytes.
 * - Supports cooperative cancellation and progress callbacks.
 */
class DuplicateScanner(private val context: Context) {
    private val cancelled = AtomicBoolean(false)
    private val mainHandler = Handler(Looper.getMainLooper())

    private val hashCacheFile: File
        get() = File(context.cacheDir, "dup_hash_cache.json")

    fun cancel() {
        cancelled.set(true)
    }

    fun scan(
        items: List<Map<String, Any?>>,
        onProgress: (processed: Int, total: Int) -> Unit
    ): Map<String, Any?> {
        cancelled.set(false)
        val cache = readCache()
        val updatedCache = JSONObject()
        val total = items.size
        val results = mutableListOf<Map<String, Any?>>()

        // Pre-group sizes so we only compute expensive SHA-256 on size-collision candidates
        val sizeCounts = HashMap<Long, Int>()
        for (item in items) {
            val size = (item["sizeBytes"] as? Number)?.toLong() ?: 0L
            if (size > 0L) {
                sizeCounts[size] = (sizeCounts[size] ?: 0) + 1
            }
        }

        var processed = 0
        for (item in items) {
            if (cancelled.get()) {
                writeCache(updatedCache)
                return mapOf(
                    "cancelled" to true,
                    "processed" to processed,
                    "items" to results
                )
            }

            val uriStr = item["contentUri"] as? String ?: ""
            val isVideo = item["isVideo"] as? Boolean ?: false
            val sizeBytes = (item["sizeBytes"] as? Number)?.toLong() ?: 0L
            val modSec = (item["dateModifiedSec"] as? Number)?.toLong() ?: 0L

            if (uriStr.isNotEmpty()) {
                val cacheKey = "${uriStr}_${modSec}_$sizeBytes"
                val cachedEntry = cache.optJSONObject(cacheKey)

                var sha256: String? = cachedEntry?.optString("sha256", "")?.ifEmpty { null }
                var dhash: String? = cachedEntry?.optString("dhash", "")?.ifEmpty { null }

                val needsExactHash = sizeBytes > 0L && (sizeCounts[sizeBytes] ?: 0) > 1
                if (needsExactHash && sha256 == null) {
                    sha256 = computeSha256(Uri.parse(uriStr))
                }
                if (!isVideo && dhash == null) {
                    dhash = computeDHash(Uri.parse(uriStr))
                }

                if (sha256 != null || dhash != null) {
                    updatedCache.put(
                        cacheKey,
                        JSONObject().apply {
                            if (sha256 != null) put("sha256", sha256)
                            if (dhash != null) put("dhash", dhash)
                        }
                    )
                }

                results.add(
                    mapOf(
                        "contentUri" to uriStr,
                        "sha256" to sha256,
                        "dhash" to dhash
                    )
                )
            }

            processed++
            if (processed % 8 == 0 || processed == total) {
                val p = processed
                mainHandler.post { onProgress(p, total) }
            }
        }

        writeCache(updatedCache)
        return mapOf(
            "cancelled" to false,
            "processed" to processed,
            "items" to results
        )
    }

    private fun computeSha256(uri: Uri): String? {
        return try {
            val digest = MessageDigest.getInstance("SHA-256")
            context.contentResolver.openInputStream(uri)?.use { stream ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    if (cancelled.get()) return null
                    val read = stream.read(buffer)
                    if (read <= 0) break
                    digest.update(buffer, 0, read)
                }
            } ?: return null
            digest.digest().joinToString("") { "%02x".format(it) }
        } catch (_: Exception) {
            null
        }
    }

    /**
     * Computes a 64-bit difference hash (dHash) from a 9x8 grayscale downsample.
     */
    private fun computeDHash(uri: Uri): String? {
        var bitmap: Bitmap? = null
        var scaled: Bitmap? = null
        return try {
            bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                context.contentResolver.loadThumbnail(uri, Size(64, 64), null)
            } else {
                val opts = BitmapFactory.Options().apply { inSampleSize = 8 }
                context.contentResolver.openInputStream(uri)?.use {
                    BitmapFactory.decodeStream(it, null, opts)
                }
            }
            if (bitmap == null) return null

            scaled = Bitmap.createScaledBitmap(bitmap, 9, 8, true)
            var hash = 0L
            var bit = 0
            for (y in 0 until 8) {
                for (x in 0 until 8) {
                    val left = luma(scaled.getPixel(x, y))
                    val right = luma(scaled.getPixel(x + 1, y))
                    if (left > right) {
                        hash = hash or (1L shl bit)
                    }
                    bit++
                }
            }
            "%016x".format(hash)
        } catch (_: Exception) {
            null
        } finally {
            if (scaled != null && scaled != bitmap) scaled.recycle()
            bitmap?.recycle()
        }
    }

    private fun luma(pixel: Int): Int {
        val r = Color.red(pixel)
        val g = Color.green(pixel)
        val b = Color.blue(pixel)
        return (r * 299 + g * 587 + b * 114) / 1000
    }

    private fun readCache(): JSONObject {
        if (!hashCacheFile.exists()) return JSONObject()
        return try {
            JSONObject(hashCacheFile.readText(Charsets.UTF_8))
        } catch (_: Exception) {
            JSONObject()
        }
    }

    private fun writeCache(cache: JSONObject) {
        try {
            hashCacheFile.writeText(cache.toString(), Charsets.UTF_8)
        } catch (_: Exception) {
        }
    }
}
