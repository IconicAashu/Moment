package com.moment.moment

import android.content.ContentValues
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Matrix
import android.graphics.Paint
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore

/**
 * Non-destructive photo editor processor.
 * Applies crop, rotation, flip, brightness, and contrast, and saves a new copy
 * into MediaStore without modifying the original image.
 */
class PhotoEditorProcessor(private val context: Context) {
    fun saveEditedCopy(
        contentUriStr: String,
        originalName: String,
        rotationDegrees: Int,
        flipHorizontal: Boolean,
        flipVertical: Boolean,
        brightness: Float,
        contrast: Float,
        cropLeft: Float,
        cropTop: Float,
        cropWidth: Float,
        cropHeight: Float
    ): String? {
        val uri = Uri.parse(contentUriStr)
        val sourceBitmap = context.contentResolver.openInputStream(uri)?.use { stream ->
            BitmapFactory.decodeStream(stream)
        } ?: return null

        var transformed: Bitmap? = null
        var cropped: Bitmap? = null
        var adjusted: Bitmap? = null
        var destUri: Uri? = null

        return try {
            val matrix = Matrix()
            val sx = if (flipHorizontal) -1f else 1f
            val sy = if (flipVertical) -1f else 1f
            matrix.postScale(sx, sy)
            if (rotationDegrees != 0) {
                matrix.postRotate(rotationDegrees.toFloat())
            }

            transformed = Bitmap.createBitmap(
                sourceBitmap,
                0,
                0,
                sourceBitmap.width,
                sourceBitmap.height,
                matrix,
                true
            )

            val cl = cropLeft.coerceIn(0f, 0.95f)
            val ct = cropTop.coerceIn(0f, 0.95f)
            val cw = cropWidth.coerceIn(0.05f, 1f - cl)
            val ch = cropHeight.coerceIn(0.05f, 1f - ct)

            val x = (cl * transformed.width).toInt().coerceIn(0, transformed.width - 1)
            val y = (ct * transformed.height).toInt().coerceIn(0, transformed.height - 1)
            val w = (cw * transformed.width).toInt().coerceIn(1, transformed.width - x)
            val h = (ch * transformed.height).toInt().coerceIn(1, transformed.height - y)

            cropped = if (x == 0 && y == 0 && w == transformed.width && h == transformed.height) {
                transformed
            } else {
                Bitmap.createBitmap(transformed, x, y, w, h)
            }

            adjusted = Bitmap.createBitmap(
                cropped.width,
                cropped.height,
                Bitmap.Config.ARGB_8888
            )
            val canvas = Canvas(adjusted)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)

            // Contrast & brightness ColorMatrix
            val c = contrast.coerceIn(0.2f, 2.0f)
            val b = (brightness.coerceIn(-1f, 1f) * 255f)
            val translate = (-0.5f * c + 0.5f) * 255f + b
            val colorMatrix = ColorMatrix(
                floatArrayOf(
                    c, 0f, 0f, 0f, translate,
                    0f, c, 0f, 0f, translate,
                    0f, 0f, c, 0f, translate,
                    0f, 0f, 0f, 1f, 0f
                )
            )
            paint.colorFilter = ColorMatrixColorFilter(colorMatrix)
            canvas.drawBitmap(cropped, 0f, 0f, paint)

            val baseName = originalName.substringBeforeLast('.', originalName)
            val outName = "${baseName}_edited_${System.currentTimeMillis()}.jpg"
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, outName)
                put(MediaStore.MediaColumns.MIME_TYPE, "image/jpeg")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(
                        MediaStore.MediaColumns.RELATIVE_PATH,
                        "${Environment.DIRECTORY_PICTURES}/MOMENT Edited"
                    )
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                }
            }

            destUri = context.contentResolver.insert(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                values
            )
            val targetUri = destUri ?: return null

            val outStream = context.contentResolver.openOutputStream(targetUri)
                ?: throw IllegalStateException("Unable to open output stream")
            val compressed = outStream.use { out ->
                adjusted.compress(Bitmap.CompressFormat.JPEG, 95, out)
            }
            if (!compressed) {
                throw IllegalStateException("Failed to compress edited image")
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val done = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                context.contentResolver.update(targetUri, done, null, null)
            }

            targetUri.toString()
        } catch (_: Exception) {
            destUri?.let {
                try {
                    context.contentResolver.delete(it, null, null)
                } catch (_: Exception) {}
            }
            null
        } finally {
            sourceBitmap.recycle()
            if (cropped != null && cropped != transformed) cropped.recycle()
            transformed?.recycle()
            adjusted?.recycle()
        }
    }
}
