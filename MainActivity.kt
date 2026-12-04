package com.moment.moment

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.IntentSender
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.graphics.Bitmap
import android.graphics.Color
import android.media.ThumbnailUtils
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import android.util.Size
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val PERMISSIONS_CHANNEL = "com.moment.moment/permissions"
        private const val MEDIASTORE_CHANNEL = "com.moment.moment/mediastore"
        private const val ACTIONS_CHANNEL = "com.moment.moment/actions"
        private const val VAULT_CHANNEL = "com.moment.moment/vault"
        private const val EDITOR_CHANNEL = "com.moment.moment/editor"
        private const val DUPLICATES_CHANNEL = "com.moment.moment/duplicates"

        private const val PERMISSION_REQUEST_CODE = 1001
        private const val INTENT_SENDER_REQUEST_CODE = 1002
        private const val PREFS_NAME = "moment_native_prefs"
        private const val KEY_PERMISSION_REQUESTED = "media_permission_requested"
    }

    private val ioExecutor = Executors.newFixedThreadPool(4)
    private val mainHandler = Handler(Looper.getMainLooper())

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingConsentResult: MethodChannel.Result? = null
    private var pendingConsentAction: (() -> Any?)? = null

    private var mediaStoreChannel: MethodChannel? = null
    private var mediaStoreObserver: ContentObserver? = null

    private lateinit var vaultManager: VaultManager
    private lateinit var actionsManager: MediaActionsManager
    private lateinit var editorProcessor: PhotoEditorProcessor
    private lateinit var duplicateScanner: DuplicateScanner
    private var duplicatesChannel: MethodChannel? = null

    private val mediaChangeRunnable = Runnable {
        mediaStoreChannel?.invokeMethod("onMediaStoreChanged", null)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        window.statusBarColor = Color.TRANSPARENT
        window.navigationBarColor = Color.TRANSPARENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            window.isNavigationBarContrastEnforced = false
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        vaultManager = VaultManager(this)
        editorProcessor = PhotoEditorProcessor(this)
        duplicateScanner = DuplicateScanner(this)
        actionsManager = MediaActionsManager(this) { intentSender, result, onGranted ->
            launchIntentSenderForConsent(intentSender, result, onGranted)
        }

        // 1. Permissions Channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PERMISSIONS_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "checkMediaPermission" -> result.success(checkMediaPermissionStatus())
                "requestMediaPermission" -> {
                    val current = checkMediaPermissionStatus()
                    if (current == 1) {
                        result.success(1)
                    } else {
                        pendingPermissionResult = result
                        requestMediaPermissions()
                    }
                }
                "openAppSettings" -> {
                    val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                        data = Uri.fromParts("package", packageName, null)
                    }
                    startActivity(intent)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // 2. MediaStore Channel
        mediaStoreChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            MEDIASTORE_CHANNEL
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "scanMedia" -> {
                        val status = checkMediaPermissionStatus()
                        if (status != 1 && status != 2) {
                            result.error("PERMISSION_DENIED", "Media permission not granted", null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            try {
                                val items = queryDeviceMedia()
                                mainHandler.post { result.success(items) }
                            } catch (e: Exception) {
                                mainHandler.post { result.error("SCAN_ERROR", e.message, null) }
                            }
                        }
                    }
                    "getThumbnail" -> {
                        val id = call.argument<Number>("id")?.toLong() ?: 0L
                        val isVideo = call.argument<Boolean>("isVideo") ?: false
                        val size = call.argument<Int>("size") ?: 360
                        val dateModifiedSec =
                            call.argument<Number>("dateModifiedSec")?.toLong() ?: 0L
                        if (id <= 0L) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            val path = getOrGenerateThumbnail(id, isVideo, size, dateModifiedSec)
                            mainHandler.post { result.success(path) }
                        }
                    }
                    "readMediaBytes" -> {
                        val contentUriStr = call.argument<String>("contentUri") ?: ""
                        if (contentUriStr.isEmpty()) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            val bytes = try {
                                contentResolver.openInputStream(Uri.parse(contentUriStr))
                                    ?.use { it.readBytes() }
                            } catch (_: Exception) {
                                null
                            }
                            mainHandler.post { result.success(bytes) }
                        }
                    }
                    "clearThumbnailCache" -> {
                        ioExecutor.execute {
                            val dir = File(cacheDir, "thumbnails")
                            val deleted = if (dir.exists()) dir.deleteRecursively() else true
                            mainHandler.post { result.success(deleted) }
                        }
                    }
                    "getThumbnailCacheSizeBytes" -> {
                        ioExecutor.execute {
                            val dir = File(cacheDir, "thumbnails")
                            val total = if (dir.exists()) {
                                dir.walkTopDown().filter { it.isFile }.sumOf { it.length() }
                            } else {
                                0L
                            }
                            mainHandler.post { result.success(total) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }

        // 3. Media Actions & Trash Channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            ACTIONS_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareMedia" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    val mime = call.argument<String>("mimeType") ?: "*/*"
                    result.success(actionsManager.shareMedia(uri, mime))
                }
                "shareMultipleMedia" -> {
                    val uris = call.argument<List<String>>("contentUris") ?: emptyList()
                    val mime = call.argument<String>("mimeType") ?: "*/*"
                    result.success(actionsManager.shareMultipleMedia(uris, mime))
                }
                "setWallpaper" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    result.success(actionsManager.setAsWallpaper(uri))
                }
                "getMediaInfo" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    ioExecutor.execute {
                        val info = actionsManager.getMediaInfo(uri)
                        mainHandler.post { result.success(info) }
                    }
                }
                "copyMedia" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    val album = call.argument<String>("targetAlbum") ?: "MOMENT"
                    val name = call.argument<String>("displayName") ?: "copy.jpg"
                    val mime = call.argument<String>("mimeType") ?: "image/jpeg"
                    val isVideo = call.argument<Boolean>("isVideo") ?: false
                    ioExecutor.execute {
                        val copied = actionsManager.copyMedia(uri, album, name, mime, isVideo)
                        mainHandler.post { result.success(copied != null) }
                    }
                }
                "moveMedia" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    val album = call.argument<String>("targetAlbum") ?: "MOMENT"
                    val name = call.argument<String>("displayName") ?: "moved.jpg"
                    val mime = call.argument<String>("mimeType") ?: "image/jpeg"
                    val isVideo = call.argument<Boolean>("isVideo") ?: false
                    actionsManager.moveMedia(uri, album, name, mime, isVideo, result)
                }
                "moveMultipleMedia" -> {
                    val items = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                    val album = call.argument<String>("targetAlbum") ?: "MOMENT"
                    actionsManager.moveMultipleMedia(items, album, result)
                }
                "renameMedia" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    val newName = call.argument<String>("newName") ?: ""
                    if (uri.isEmpty() || newName.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    actionsManager.renameMedia(uri, newName, result)
                }
                "moveToTrash" -> {
                    val uris = call.argument<List<String>>("contentUris") ?: emptyList()
                    actionsManager.moveToTrash(uris, result)
                }
                "queryTrashedMedia" -> {
                    ioExecutor.execute {
                        val items = actionsManager.queryTrashedMedia()
                        mainHandler.post { result.success(items) }
                    }
                }
                "restoreFromTrash" -> {
                    val uris = call.argument<List<String>>("contentUris") ?: emptyList()
                    actionsManager.restoreFromTrash(uris, result)
                }
                "deletePermanently" -> {
                    val uris = call.argument<List<String>>("contentUris") ?: emptyList()
                    actionsManager.deletePermanently(uris, result)
                }
                "getAppVersionInfo" -> {
                    try {
                        val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            packageManager.getPackageInfo(
                                packageName,
                                PackageManager.PackageInfoFlags.of(0)
                            )
                        } else {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo(packageName, 0)
                        }
                        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                            pkgInfo.longVersionCode
                        } else {
                            @Suppress("DEPRECATION")
                            pkgInfo.versionCode.toLong()
                        }
                        result.success(
                            mapOf(
                                "versionName" to (pkgInfo.versionName ?: "1.0.0"),
                                "versionCode" to versionCode
                            )
                        )
                    } catch (_: Exception) {
                        result.success(mapOf("versionName" to "1.0.0", "versionCode" to 1L))
                    }
                }
                "launchExternalUri" -> {
                    val uriStr = call.argument<String>("uri") ?: ""
                    if (uriStr.isEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val parsed = Uri.parse(uriStr)
                        val action = if (parsed.scheme.equals("mailto", ignoreCase = true)) {
                            Intent.ACTION_SENDTO
                        } else {
                            Intent.ACTION_VIEW
                        }
                        val intent = Intent(action, parsed).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (_: ActivityNotFoundException) {
                        result.success(false)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 4. Private Vault & Biometrics Channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            VAULT_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isPinConfigured" -> result.success(vaultManager.isPinConfigured())
                "setPin" -> {
                    val pin = call.argument<String>("pin") ?: ""
                    ioExecutor.execute {
                        val ok = vaultManager.setPin(pin)
                        mainHandler.post { result.success(ok) }
                    }
                }
                "verifyPin" -> {
                    val pin = call.argument<String>("pin") ?: ""
                    ioExecutor.execute {
                        val ok = vaultManager.verifyPin(pin)
                        mainHandler.post { result.success(ok) }
                    }
                }
                "canUseBiometrics" -> {
                    val bm = BiometricManager.from(this)
                    val authenticators =
                        BiometricManager.Authenticators.BIOMETRIC_STRONG or
                            BiometricManager.Authenticators.DEVICE_CREDENTIAL
                    result.success(
                        bm.canAuthenticate(authenticators) == BiometricManager.BIOMETRIC_SUCCESS
                    )
                }
                "authenticateBiometric" -> authenticateWithBiometrics(result)
                "listVaultItems" -> {
                    ioExecutor.execute {
                        val items = vaultManager.listVaultItems()
                        mainHandler.post { result.success(items) }
                    }
                }
                "importToVault" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    val name = call.argument<String>("displayName") ?: "vault_item"
                    val mime = call.argument<String>("mimeType") ?: "image/jpeg"
                    val isVideo = call.argument<Boolean>("isVideo") ?: false
                    val durationMs = call.argument<Number>("durationMs")?.toLong() ?: 0L
                    val width = call.argument<Int>("width") ?: 0
                    val height = call.argument<Int>("height") ?: 0
                    ioExecutor.execute {
                        val imported = vaultManager.importMedia(
                            uri,
                            name,
                            mime,
                            isVideo,
                            durationMs,
                            width,
                            height
                        )
                        mainHandler.post {
                            if (imported == null) {
                                result.success(null)
                            } else {
                                // Remove original from MediaStore so it disappears from public gallery
                                actionsManager.deletePermanently(listOf(uri), object : MethodChannel.Result {
                                    override fun success(r: Any?) = result.success(imported)
                                    override fun error(c: String, m: String?, d: Any?) = result.success(imported)
                                    override fun notImplemented() = result.success(imported)
                                })
                            }
                        }
                    }
                }
                "decryptForViewing" -> {
                    val vaultId = call.argument<String>("vaultId") ?: ""
                    ioExecutor.execute {
                        val path = vaultManager.decryptForViewing(vaultId)
                        mainHandler.post { result.success(path) }
                    }
                }
                "exportFromVault" -> {
                    val vaultId = call.argument<String>("vaultId") ?: ""
                    ioExecutor.execute {
                        val ok = vaultManager.exportToGallery(vaultId)
                        mainHandler.post { result.success(ok) }
                    }
                }
                "deleteVaultItem" -> {
                    val vaultId = call.argument<String>("vaultId") ?: ""
                    ioExecutor.execute {
                        val ok = vaultManager.deleteVaultItem(vaultId)
                        mainHandler.post { result.success(ok) }
                    }
                }
                "clearViewCache" -> {
                    ioExecutor.execute {
                        vaultManager.clearViewCache()
                        mainHandler.post { result.success(true) }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 5. Photo Editor Channel
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EDITOR_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveEditedCopy" -> {
                    val uri = call.argument<String>("contentUri") ?: ""
                    val name = call.argument<String>("displayName") ?: "photo.jpg"
                    val rot = call.argument<Int>("rotationDegrees") ?: 0
                    val flipH = call.argument<Boolean>("flipHorizontal") ?: false
                    val flipV = call.argument<Boolean>("flipVertical") ?: false
                    val brightness = call.argument<Double>("brightness")?.toFloat() ?: 0f
                    val contrast = call.argument<Double>("contrast")?.toFloat() ?: 1f
                    val cropL = call.argument<Double>("cropLeft")?.toFloat() ?: 0f
                    val cropT = call.argument<Double>("cropTop")?.toFloat() ?: 0f
                    val cropW = call.argument<Double>("cropWidth")?.toFloat() ?: 1f
                    val cropH = call.argument<Double>("cropHeight")?.toFloat() ?: 1f

                    ioExecutor.execute {
                        val savedUri = editorProcessor.saveEditedCopy(
                            uri,
                            name,
                            rot,
                            flipH,
                            flipV,
                            brightness,
                            contrast,
                            cropL,
                            cropT,
                            cropW,
                            cropH
                        )
                        mainHandler.post { result.success(savedUri) }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // 6. Duplicate Scanner Channel
        duplicatesChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DUPLICATES_CHANNEL
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "scanDuplicates" -> {
                        val rawItems = call.argument<List<Map<String, Any?>>>("items") ?: emptyList()
                        ioExecutor.execute {
                            val outcome = duplicateScanner.scan(rawItems) { processed, total ->
                                duplicatesChannel?.invokeMethod(
                                    "onScanProgress",
                                    mapOf("processed" to processed, "total" to total)
                                )
                            }
                            mainHandler.post { result.success(outcome) }
                        }
                    }
                    "cancelScan" -> {
                        duplicateScanner.cancel()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }

        registerMediaStoreObserver()
    }

    override fun onDestroy() {
        duplicateScanner.cancel()
        mediaStoreObserver?.let { contentResolver.unregisterContentObserver(it) }
        mainHandler.removeCallbacks(mediaChangeRunnable)
        vaultManager.clearViewCache()
        ioExecutor.shutdown()
        super.onDestroy()
    }

    private fun launchIntentSenderForConsent(
        intentSender: IntentSender,
        result: MethodChannel.Result,
        onGranted: () -> Any?
    ) {
        if (pendingConsentResult != null) {
            result.error("BUSY", "Another system permission prompt is active", null)
            return
        }
        pendingConsentResult = result
        pendingConsentAction = onGranted
        try {
            startIntentSenderForResult(
                intentSender,
                INTENT_SENDER_REQUEST_CODE,
                null,
                0,
                0,
                0
            )
        } catch (e: Exception) {
            pendingConsentResult = null
            pendingConsentAction = null
            result.success(false)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == INTENT_SENDER_REQUEST_CODE) {
            val result = pendingConsentResult
            val action = pendingConsentAction
            pendingConsentResult = null
            pendingConsentAction = null
            if (result != null) {
                if (resultCode == Activity.RESULT_OK) {
                    ioExecutor.execute {
                        val outcome = try {
                            action?.invoke() ?: true
                        } catch (_: Exception) {
                            false
                        }
                        mainHandler.post { result.success(outcome) }
                    }
                } else {
                    result.success(false)
                }
            }
        }
    }

    private fun authenticateWithBiometrics(result: MethodChannel.Result) {
        val executor = ContextCompat.getMainExecutor(this)
        val prompt = BiometricPrompt(
            this,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult) {
                    super.onAuthenticationSucceeded(authResult)
                    result.success(true)
                }

                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    super.onAuthenticationError(errorCode, errString)
                    result.success(false)
                }
            }
        )
        val promptInfo = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Unlock Private Vault")
            .setSubtitle("Verify your identity to access vaulted media")
            .setAllowedAuthenticators(
                BiometricManager.Authenticators.BIOMETRIC_STRONG or
                    BiometricManager.Authenticators.DEVICE_CREDENTIAL
            )
            .build()
        prompt.authenticate(promptInfo)
    }

    private fun checkMediaPermissionStatus(): Int {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val imagesGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.READ_MEDIA_IMAGES
            ) == PackageManager.PERMISSION_GRANTED
            val videoGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.READ_MEDIA_VIDEO
            ) == PackageManager.PERMISSION_GRANTED
            if (imagesGranted || videoGranted) return 1

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                val visualUserSelected = ContextCompat.checkSelfPermission(
                    this,
                    Manifest.permission.READ_MEDIA_VISUAL_USER_SELECTED
                ) == PackageManager.PERMISSION_GRANTED
                if (visualUserSelected) return 2
            }

            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.getBoolean(KEY_PERMISSION_REQUESTED, false)) return 0

            val showRationale = ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.READ_MEDIA_IMAGES
            ) || ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.READ_MEDIA_VIDEO
            )
            return if (showRationale) 3 else 4
        } else {
            val storageGranted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.READ_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
            if (storageGranted) return 1

            val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            if (!prefs.getBoolean(KEY_PERMISSION_REQUESTED, false)) return 0

            val showRationale = ActivityCompat.shouldShowRequestPermissionRationale(
                this,
                Manifest.permission.READ_EXTERNAL_STORAGE
            )
            return if (showRationale) 3 else 4
        }
    }

    private fun requestMediaPermissions() {
        getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_PERMISSION_REQUESTED, true)
            .apply()

        val permissions = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            arrayOf(
                Manifest.permission.READ_MEDIA_IMAGES,
                Manifest.permission.READ_MEDIA_VIDEO
            )
        } else {
            arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        ActivityCompat.requestPermissions(this, permissions, PERMISSION_REQUEST_CODE)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val pending = pendingPermissionResult
            pendingPermissionResult = null
            pending?.success(checkMediaPermissionStatus())
        }
    }

    private fun registerMediaStoreObserver() {
        val observer = object : ContentObserver(mainHandler) {
            override fun onChange(selfChange: Boolean) {
                mainHandler.removeCallbacks(mediaChangeRunnable)
                mainHandler.postDelayed(mediaChangeRunnable, 400L)
            }
        }
        mediaStoreObserver = observer
        contentResolver.registerContentObserver(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            true,
            observer
        )
        contentResolver.registerContentObserver(
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI,
            true,
            observer
        )
    }

    private fun queryDeviceMedia(): List<Map<String, Any?>> {
        val results = mutableListOf<Map<String, Any?>>()
        val uri = MediaStore.Files.getContentUri("external")

        val projection = arrayOf(
            MediaStore.Files.FileColumns._ID,
            MediaStore.Files.FileColumns.MEDIA_TYPE,
            MediaStore.Files.FileColumns.DISPLAY_NAME,
            MediaStore.Files.FileColumns.MIME_TYPE,
            MediaStore.Files.FileColumns.DATE_ADDED,
            MediaStore.Files.FileColumns.DATE_MODIFIED,
            MediaStore.MediaColumns.DATE_TAKEN,
            MediaStore.MediaColumns.WIDTH,
            MediaStore.MediaColumns.HEIGHT,
            MediaStore.MediaColumns.DURATION,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.BUCKET_ID,
            MediaStore.MediaColumns.BUCKET_DISPLAY_NAME
        )

        val baseSelection =
            "(${MediaStore.Files.FileColumns.MEDIA_TYPE}=? OR ${MediaStore.Files.FileColumns.MEDIA_TYPE}=?)"
        val selection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            "$baseSelection AND ${MediaStore.MediaColumns.IS_PENDING}=0"
        } else {
            baseSelection
        }
        val selectionArgs = arrayOf(
            MediaStore.Files.FileColumns.MEDIA_TYPE_IMAGE.toString(),
            MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO.toString()
        )
        val sortOrder = "${MediaStore.Files.FileColumns.DATE_ADDED} DESC"

        contentResolver.query(uri, projection, selection, selectionArgs, sortOrder)?.use { cursor ->
            val idCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns._ID)
            val typeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MEDIA_TYPE)
            val nameCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DISPLAY_NAME)
            val mimeCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.MIME_TYPE)
            val addedCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_ADDED)
            val modCol = cursor.getColumnIndexOrThrow(MediaStore.Files.FileColumns.DATE_MODIFIED)
            val takenCol = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_TAKEN)
            val widthCol = cursor.getColumnIndex(MediaStore.MediaColumns.WIDTH)
            val heightCol = cursor.getColumnIndex(MediaStore.MediaColumns.HEIGHT)
            val durCol = cursor.getColumnIndex(MediaStore.MediaColumns.DURATION)
            val sizeCol = cursor.getColumnIndex(MediaStore.MediaColumns.SIZE)
            val bucketIdCol = cursor.getColumnIndex(MediaStore.MediaColumns.BUCKET_ID)
            val bucketNameCol = cursor.getColumnIndex(MediaStore.MediaColumns.BUCKET_DISPLAY_NAME)

            while (cursor.moveToNext()) {
                val id = cursor.getLong(idCol)
                val isVideo = cursor.getInt(typeCol) == MediaStore.Files.FileColumns.MEDIA_TYPE_VIDEO
                val contentUri = if (isVideo) {
                    ContentUris.withAppendedId(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, id)
                } else {
                    ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
                }

                val dateAddedSec = cursor.getLong(addedCol)
                val dateModifiedSec = cursor.getLong(modCol)
                val dateTakenMs = if (takenCol >= 0 && !cursor.isNull(takenCol)) {
                    cursor.getLong(takenCol)
                } else {
                    dateAddedSec * 1000L
                }
                val effectiveDateMs = if (dateTakenMs > 0L) dateTakenMs else dateAddedSec * 1000L

                results.add(
                    mapOf(
                        "id" to id,
                        "contentUri" to contentUri.toString(),
                        "displayName" to (cursor.getString(nameCol) ?: "Media"),
                        "mimeType" to (cursor.getString(mimeCol) ?: ""),
                        "isVideo" to isVideo,
                        "dateTakenMs" to effectiveDateMs,
                        "dateModifiedSec" to dateModifiedSec,
                        "width" to (if (widthCol >= 0) cursor.getInt(widthCol) else 0),
                        "height" to (if (heightCol >= 0) cursor.getInt(heightCol) else 0),
                        "durationMs" to (if (durCol >= 0 && isVideo) cursor.getLong(durCol) else 0L),
                        "sizeBytes" to (if (sizeCol >= 0) cursor.getLong(sizeCol) else 0L),
                        "bucketId" to (if (bucketIdCol >= 0) cursor.getString(bucketIdCol) ?: "" else ""),
                        "bucketName" to (if (bucketNameCol >= 0) cursor.getString(bucketNameCol) ?: "Other" else "Other")
                    )
                )
            }
        }
        results.sortByDescending { (it["dateTakenMs"] as? Long) ?: 0L }
        return results
    }

    private fun getOrGenerateThumbnail(
        id: Long,
        isVideo: Boolean,
        size: Int,
        dateModifiedSec: Long
    ): String? {
        val thumbDir = File(cacheDir, "thumbnails").apply { if (!exists()) mkdirs() }
        val prefix = if (isVideo) "vid" else "img"
        val outFile = File(thumbDir, "${prefix}_${id}_${dateModifiedSec}_$size.jpg")
        if (outFile.exists() && outFile.length() > 0L) {
            return outFile.absolutePath
        }

        val contentUri = if (isVideo) {
            ContentUris.withAppendedId(MediaStore.Video.Media.EXTERNAL_CONTENT_URI, id)
        } else {
            ContentUris.withAppendedId(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, id)
        }

        var bitmap: Bitmap? = null
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                bitmap = contentResolver.loadThumbnail(contentUri, Size(size, size), null)
            } else {
                @Suppress("DEPRECATION")
                bitmap = if (isVideo) {
                    MediaStore.Video.Thumbnails.getThumbnail(
                        contentResolver,
                        id,
                        MediaStore.Video.Thumbnails.MINI_KIND,
                        null
                    )
                } else {
                    MediaStore.Images.Thumbnails.getThumbnail(
                        contentResolver,
                        id,
                        MediaStore.Images.Thumbnails.MINI_KIND,
                        null
                    )
                }
            }
        } catch (_: Exception) {
            bitmap = null
        }

        if (bitmap == null) return null

        return try {
            val scaled = if (bitmap.width > size || bitmap.height > size) {
                ThumbnailUtils.extractThumbnail(bitmap, size, size)
            } else {
                bitmap
            }
            FileOutputStream(outFile).use { stream ->
                scaled.compress(Bitmap.CompressFormat.JPEG, 85, stream)
            }
            if (scaled != bitmap) scaled.recycle()
            bitmap.recycle()
            outFile.absolutePath
        } catch (_: Exception) {
            bitmap.recycle()
            null
        }
    }
}
