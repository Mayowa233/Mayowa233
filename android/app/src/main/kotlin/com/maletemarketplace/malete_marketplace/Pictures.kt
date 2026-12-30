package com.maletemarketplace.malete_marketplace

import android.Manifest
import android.content.ClipData
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import java.io.File
import java.io.IOException
import java.io.OutputStream

/** Lets another app read the one picture they're sending to it, and nothing else. */
class PictureProvider : FileProvider()

/** A seller's card: with the phone's photos, or in another app. */
object Pictures {
    private const val ALBUM = "Malete Marketplace"

    /** Newer phones let an app add photos without asking. */
    fun allowed(c: Context) = Build.VERSION.SDK_INT >= 29 ||
        c.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED

    private fun file(name: String) = name.replace(Regex("['’]"), "").replace(Regex("[^\\p{L}\\p{N}]+"), " ").trim().ifEmpty { "Card" } + ".jpg"

    /** A photo is much smaller this way, and it looks the same. */
    private fun write(png: ByteArray, to: OutputStream) {
        val picture = BitmapFactory.decodeByteArray(png, 0, png.size) ?: throw IOException("Not a picture")
        if (!to.use { picture.compress(Bitmap.CompressFormat.JPEG, 94, it) }) throw IOException("Not written")
    }

    fun keep(c: Context, png: ByteArray, name: String): Boolean {
        if (Build.VERSION.SDK_INT < 29) {
            @Suppress("DEPRECATION")
            val folder = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), ALBUM)
            folder.mkdirs()
            val to = File(folder, file(name))
            write(png, to.outputStream())
            MediaScannerConnection.scanFile(c, arrayOf(to.path), arrayOf("image/jpeg"), null)
            return true
        }
        val photos = MediaStore.Images.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        val about = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, file(name))
            put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg")
            put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/$ALBUM")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val at = c.contentResolver.insert(photos, about) ?: return false
        try {
            write(png, c.contentResolver.openOutputStream(at) ?: throw IOException("Nowhere to write"))
            c.contentResolver.update(at, ContentValues().apply { put(MediaStore.Images.Media.IS_PENDING, 0) }, null, null)
        } catch (e: Exception) {
            c.contentResolver.delete(at, null, null)
            throw e
        }
        return true
    }

    fun toSend(c: Context, png: ByteArray, name: String): Uri {
        val to = File(File(c.cacheDir, "cards").apply { mkdirs() }, file(name))
        write(png, to.outputStream())
        return FileProvider.getUriForFile(c, "${c.packageName}.cards", to)
    }

    fun sending(picture: Uri, words: String?): Intent {
        val i = Intent(Intent.ACTION_SEND)
            .setType("image/jpeg")
            .putExtra(Intent.EXTRA_STREAM, picture)
            .putExtra(Intent.EXTRA_TEXT, words)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        i.clipData = ClipData.newRawUri(null, picture)
        return Intent.createChooser(i, null)
    }
}
