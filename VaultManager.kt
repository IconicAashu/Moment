package com.moment.moment

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.media.ThumbnailUtils
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.util.Size
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.security.KeyStore
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.CipherInputStream
import javax.crypto.CipherOutputStream
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec

/**
 * Cryptographic Private Vault backed by AndroidKeyStore AES-256-GCM
 * and PBKDF2-HMAC-SHA256 PIN verification.
 */
class VaultManager(private val context: Context) {
    companion object {
        private const val KEY_ALIAS = "moment_vault_master_key"
        private const val PREFS_NAME = "moment_vault_prefs"
        private const val KEY_PIN_HASH = "pin_hash"
        private const val KEY_PIN_SALT = "pin_salt"
        private const val KEY_PIN_ITERATIONS = "pin_iterations"
        private const val GCM_TAG_BITS = 128
        private const val IV_LENGTH = 12
        private const val LEGACY_PBKDF2_ITERATIONS = 10_000
        private const val STRONG_PBKDF2_ITERATIONS = 600_000
    }

    private val vaultDir: File
        get() = File(context.filesDir, "vault").apply { if (!exists()) mkdirs() }

    private val viewCacheDir: File
        get() = File(context.cacheDir, "vault_view").apply { if (!exists()) mkdirs() }

    private val viewThumbsDir: File
        get() = File(viewCacheDir, "thumbs").apply { if (!exists()) mkdirs() }

    private val thumbCacheDir: File
        get() = File(context.filesDir, "vault_thumbs").apply { if (!exists()) mkdirs() }

    private val indexFile: File
        get() = File(vaultDir, "vault_index.enc")

    fun isPinConfigured(): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return !prefs.getString(KEY_PIN_HASH, null).isNullOrEmpty()
    }

    fun setPin(pin: String): Boolean {
        if (pin.length < 4) return false
        val salt = ByteArray(16).also { SecureRandom().nextBytes(it) }
        val hash = pbkdf2(pin, salt, STRONG_PBKDF2_ITERATIONS)
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_PIN_SALT, Base64.encodeToString(salt, Base64.NO_WRAP))
            .putString(KEY_PIN_HASH, Base64.encodeToString(hash, Base64.NO_WRAP))
            .putInt(KEY_PIN_ITERATIONS, STRONG_PBKDF2_ITERATIONS)
            .apply()
        return true
    }

    fun verifyPin(pin: String): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val saltB64 = prefs.getString(KEY_PIN_SALT, null) ?: return false
        val hashB64 = prefs.getString(KEY_PIN_HASH, null) ?: return false
        val salt = Base64.decode(saltB64, Base64.NO_WRAP)
        val expected = Base64.decode(hashB64, Base64.NO_WRAP)
        val storedIterations = prefs.getInt(KEY_PIN_ITERATIONS, LEGACY_PBKDF2_ITERATIONS)
        val actual = pbkdf2(pin, salt, storedIterations)
        val valid = MessageDigest.isEqual(expected, actual)
        if (valid && storedIterations < STRONG_PBKDF2_ITERATIONS) {
            val newSalt = ByteArray(16).also { SecureRandom().nextBytes(it) }
            val upgradedHash = pbkdf2(pin, newSalt, STRONG_PBKDF2_ITERATIONS)
            prefs.edit()
                .putString(KEY_PIN_SALT, Base64.encodeToString(newSalt, Base64.NO_WRAP))
                .putString(KEY_PIN_HASH, Base64.encodeToString(upgradedHash, Base64.NO_WRAP))
                .putInt(KEY_PIN_ITERATIONS, STRONG_PBKDF2_ITERATIONS)
                .apply()
        }
        return valid
    }

    fun listVaultItems(): List<Map<String, Any?>> {
        val array = readIndexArray()
        val list = mutableListOf<Map<String, Any?>>()
        var indexMigrated = false
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            val vaultId = obj.getString("vaultId")
            val storedThumbPath = obj.optString("thumbPath", "")
            val resolvedThumb = resolveDecryptedThumbForSession(
                vaultId = vaultId,
                storedThumbPath = storedThumbPath,
                onMigrated = { newEncryptedPath ->
                    obj.put("thumbPath", newEncryptedPath)
                    indexMigrated = true
                }
            )
            list.add(
                mapOf(
                    "vaultId" to vaultId,
                    "displayName" to obj.getString("displayName"),
                    "mimeType" to obj.optString("mimeType", "image/jpeg"),
                    "isVideo" to obj.optBoolean("isVideo", false),
                    "durationMs" to obj.optLong("durationMs", 0L),
                    "sizeBytes" to obj.optLong("sizeBytes", 0L),
                    "width" to obj.optInt("width", 0),
                    "height" to obj.optInt("height", 0),
                    "dateAddedMs" to obj.optLong("dateAddedMs", 0L),
                    "thumbPath" to (resolvedThumb ?: "")
                )
            )
        }
        if (indexMigrated) {
            writeIndexArray(array)
        }
        return list
    }

    fun importMedia(
        contentUriStr: String,
        displayName: String,
        mimeType: String,
        isVideo: Boolean,
        durationMs: Long,
        width: Int,
        height: Int
    ): Map<String, Any?>? {
        val uri = Uri.parse(contentUriStr)
        val vaultId = UUID.randomUUID().toString()
        val encryptedFile = File(vaultDir, "$vaultId.mvault")

        // Generate thumbnail before deleting original
        val thumbPath = generateVaultThumbnail(uri, vaultId, isVideo)

        var copiedBytes = 0L
        try {
            val key = getOrCreateMasterKey()
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, key)
            val iv = cipher.iv

            val input = context.contentResolver.openInputStream(uri)
            if (input == null) {
                if (thumbPath != null) File(thumbPath).delete()
                return null
            }
            input.use { stream ->
                FileOutputStream(encryptedFile).use { fileOut ->
                    fileOut.write(iv.size)
                    fileOut.write(iv)
                    CipherOutputStream(fileOut, cipher).use { cipherOut ->
                        val buffer = ByteArray(64 * 1024)
                        while (true) {
                            val read = stream.read(buffer)
                            if (read <= 0) break
                            cipherOut.write(buffer, 0, read)
                            copiedBytes += read
                        }
                    }
                }
            }
        } catch (_: Exception) {
            encryptedFile.delete()
            if (thumbPath != null) File(thumbPath).delete()
            return null
        }

        val entry = JSONObject().apply {
            put("vaultId", vaultId)
            put("displayName", displayName)
            put("mimeType", mimeType)
            put("isVideo", isVideo)
            put("durationMs", durationMs)
            put("sizeBytes", copiedBytes)
            put("width", width)
            put("height", height)
            put("dateAddedMs", System.currentTimeMillis())
            put("thumbPath", thumbPath ?: "")
        }

        val array = readIndexArray()
        array.put(entry)
        writeIndexArray(array)

        val sessionThumb = if (thumbPath != null) {
            resolveDecryptedThumbForSession(vaultId, thumbPath) {}
        } else {
            null
        }

        return mapOf(
            "vaultId" to vaultId,
            "displayName" to displayName,
            "mimeType" to mimeType,
            "isVideo" to isVideo,
            "durationMs" to durationMs,
            "sizeBytes" to copiedBytes,
            "width" to width,
            "height" to height,
            "dateAddedMs" to entry.getLong("dateAddedMs"),
            "thumbPath" to (sessionThumb ?: "")
        )
    }

    fun decryptForViewing(vaultId: String): String? {
        val obj = findEntry(vaultId) ?: return null
        val displayName = obj.optString("displayName", "vault_item")
        val encryptedFile = File(vaultDir, "$vaultId.mvault")
        if (!encryptedFile.exists()) return null

        val ext = displayName.substringAfterLast('.', "")
        val outName = if (ext.isNotEmpty()) "$vaultId.$ext" else vaultId
        val outFile = File(viewCacheDir, outName)
        if (outFile.exists() && outFile.length() > 0L) {
            return outFile.absolutePath
        }

        decryptFile(encryptedFile, outFile)
        return outFile.absolutePath
    }

    fun exportToGallery(vaultId: String): Boolean {
        val obj = findEntry(vaultId) ?: return false
        val encryptedFile = File(vaultDir, "$vaultId.mvault")
        if (!encryptedFile.exists()) return false

        val displayName = obj.optString("displayName", "Restored_${System.currentTimeMillis()}")
        val mimeType = obj.optString("mimeType", "image/jpeg")
        val isVideo = obj.optBoolean("isVideo", false)

        val collection = if (isVideo) {
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }

        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, displayName)
            put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val baseDir = if (isVideo) {
                    Environment.DIRECTORY_MOVIES
                } else {
                    Environment.DIRECTORY_PICTURES
                }
                put(MediaStore.MediaColumns.RELATIVE_PATH, "$baseDir/MOMENT Restored")
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
        }

        val destUri = context.contentResolver.insert(collection, values) ?: return false
        val tempOut = File(viewCacheDir, "${vaultId}_export.tmp")
        return try {
            decryptFile(encryptedFile, tempOut)
            val outStream = context.contentResolver.openOutputStream(destUri)
                ?: throw IllegalStateException("Cannot open export output stream")
            outStream.use { out ->
                FileInputStream(tempOut).use { it.copyTo(out) }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val doneValues = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                context.contentResolver.update(destUri, doneValues, null, null)
            }
            deleteVaultItem(vaultId)
            true
        } catch (_: Exception) {
            context.contentResolver.delete(destUri, null, null)
            false
        } finally {
            tempOut.delete()
        }
    }

    fun deleteVaultItem(vaultId: String): Boolean {
        val array = readIndexArray()
        val updated = JSONArray()
        var removed = false
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            if (obj.getString("vaultId") == vaultId) {
                removed = true
                val thumbPath = obj.optString("thumbPath", "")
                if (thumbPath.isNotEmpty()) {
                    File(thumbPath).delete()
                }
            } else {
                updated.put(obj)
            }
        }
        File(vaultDir, "$vaultId.mvault").delete()
        viewCacheDir.listFiles()?.forEach {
            if (it.name.startsWith(vaultId)) it.delete()
        }
        if (removed) {
            writeIndexArray(updated)
        }
        return removed
    }

    fun clearViewCache() {
        viewCacheDir.deleteRecursively()
    }

    private fun generateVaultThumbnail(uri: Uri, vaultId: String, isVideo: Boolean): String? {
        return try {
            val bitmap: Bitmap? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                context.contentResolver.loadThumbnail(uri, Size(360, 360), null)
            } else {
                null
            }
            if (bitmap == null) return null
            val scaled = ThumbnailUtils.extractThumbnail(bitmap, 360, 360)
            val jpegBytes = ByteArrayOutputStream().use { baos ->
                scaled.compress(Bitmap.CompressFormat.JPEG, 82, baos)
                baos.toByteArray()
            }
            if (scaled != bitmap) scaled.recycle()
            bitmap.recycle()

            val encryptedThumb = File(thumbCacheDir, "$vaultId.mvthumb")
            encryptBytes(jpegBytes, encryptedThumb)
            encryptedThumb.absolutePath
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveDecryptedThumbForSession(
        vaultId: String,
        storedThumbPath: String,
        onMigrated: (String) -> Unit
    ): String? {
        if (storedThumbPath.isEmpty()) return null
        val sessionOut = File(viewThumbsDir, "$vaultId.jpg")
        if (sessionOut.exists() && sessionOut.length() > 0L) {
            return sessionOut.absolutePath
        }

        val sourceFile = File(storedThumbPath)
        if (!sourceFile.exists()) return null

        return try {
            if (storedThumbPath.endsWith(".mvthumb")) {
                decryptFile(sourceFile, sessionOut)
                sessionOut.absolutePath
            } else {
                // Migrate legacy plaintext thumbnail to AES-256-GCM encrypted .mvthumb
                val bytes = sourceFile.readBytes()
                val encryptedThumb = File(thumbCacheDir, "$vaultId.mvthumb")
                encryptBytes(bytes, encryptedThumb)
                sourceFile.delete()
                onMigrated(encryptedThumb.absolutePath)
                sessionOut.writeBytes(bytes)
                sessionOut.absolutePath
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun encryptBytes(plainBytes: ByteArray, dest: File) {
        val key = getOrCreateMasterKey()
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key)
        val iv = cipher.iv
        FileOutputStream(dest).use { fileOut ->
            fileOut.write(iv.size)
            fileOut.write(iv)
            CipherOutputStream(fileOut, cipher).use { cipherOut ->
                cipherOut.write(plainBytes)
            }
        }
    }

    private fun decryptFile(source: File, dest: File) {
        FileInputStream(source).use { fileIn ->
            val ivLen = fileIn.read()
            if (ivLen <= 0 || ivLen > 32) {
                throw IllegalStateException("Corrupt vault header")
            }
            val iv = ByteArray(ivLen)
            var readTotal = 0
            while (readTotal < ivLen) {
                val r = fileIn.read(iv, readTotal, ivLen - readTotal)
                if (r < 0) throw IllegalStateException("Truncated vault IV")
                readTotal += r
            }
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, getOrCreateMasterKey(), GCMParameterSpec(GCM_TAG_BITS, iv))
            CipherInputStream(fileIn, cipher).use { cipherIn ->
                FileOutputStream(dest).use { out ->
                    cipherIn.copyTo(out)
                }
            }
        }
    }

    private fun readIndexArray(): JSONArray {
        if (!indexFile.exists()) return JSONArray()
        return try {
            val json = FileInputStream(indexFile).use { fileIn ->
                val ivLen = fileIn.read()
                if (ivLen <= 0 || ivLen > 32) {
                    throw IllegalStateException("Corrupt vault index header")
                }
                val iv = ByteArray(ivLen)
                var readTotal = 0
                while (readTotal < ivLen) {
                    val r = fileIn.read(iv, readTotal, ivLen - readTotal)
                    if (r < 0) throw IllegalStateException("Truncated vault index IV")
                    readTotal += r
                }
                val cipher = Cipher.getInstance("AES/GCM/NoPadding")
                cipher.init(
                    Cipher.DECRYPT_MODE,
                    getOrCreateMasterKey(),
                    GCMParameterSpec(GCM_TAG_BITS, iv)
                )
                CipherInputStream(fileIn, cipher).use { cipherIn ->
                    cipherIn.readBytes().toString(Charsets.UTF_8)
                }
            }
            JSONArray(json)
        } catch (_: Exception) {
            JSONArray()
        }
    }

    private fun writeIndexArray(array: JSONArray) {
        val key = getOrCreateMasterKey()
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key)
        val iv = cipher.iv
        FileOutputStream(indexFile).use { fileOut ->
            fileOut.write(iv.size)
            fileOut.write(iv)
            CipherOutputStream(fileOut, cipher).use { cipherOut ->
                cipherOut.write(array.toString().toByteArray(Charsets.UTF_8))
            }
        }
    }

    private fun findEntry(vaultId: String): JSONObject? {
        val array = readIndexArray()
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            if (obj.getString("vaultId") == vaultId) return obj
        }
        return null
    }

    private fun getOrCreateMasterKey(): SecretKey {
        val keyStore = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = keyStore.getKey(KEY_ALIAS, null) as? SecretKey
        if (existing != null) return existing

        val generator = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES,
            "AndroidKeyStore"
        )
        val spec = KeyGenParameterSpec.Builder(
            KEY_ALIAS,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        generator.init(spec)
        return generator.generateKey()
    }

    private fun pbkdf2(pin: String, salt: ByteArray, iterations: Int): ByteArray {
        val spec = PBEKeySpec(pin.toCharArray(), salt, iterations, 256)
        return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
            .generateSecret(spec)
            .encoded
    }
}
