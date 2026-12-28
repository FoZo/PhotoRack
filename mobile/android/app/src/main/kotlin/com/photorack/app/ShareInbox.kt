package com.photorack.app

import android.app.Activity
import android.content.ContentResolver
import android.content.ContentUris
import android.content.Intent
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import android.util.Size
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors

/**
 * Photos and videos other apps send with "Share": the gallery hands over content addresses, which
 * the app copies to a file when it uploads them. The right to read them ends with the activity
 * that received them.
 */
class ShareInbox(private val activity: Activity, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "photorack/share").also { it.setMethodCallHandler(this) }
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val resolver get() = activity.contentResolver
    private var pending: List<Uri> = emptyList()

    /** Keeps what a share intent carries until the app asks for it; other intents are left alone. */
    fun receive(intent: Intent?) {
        val uris = when (intent?.action) {
            Intent.ACTION_SEND -> listOfNotNull(stream(intent))
            Intent.ACTION_SEND_MULTIPLE -> streams(intent)
            else -> return
        }
        // Only content addresses: a file path could point into the app's own private files.
        pending = uris.filter { it.scheme == ContentResolver.SCHEME_CONTENT }.distinct()
        channel.invokeMethod("incoming", null)
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "take" -> {
                val uris = pending
                pending = emptyList()
                inBackground(result) { uris.map { describe(inMediaStore(it) ?: it) } }
            }
            "thumb" -> inBackground(result) { thumb(Uri.parse(call.arguments as String)) }
            "copy" -> inBackground(result) {
                copy(Uri.parse(call.argument<String>("uri")!!), File(call.argument<String>("path")!!))
                null // Unit cannot be sent back
            }
            // Back to the app that shared.
            "leave" -> result.success(activity.moveTaskToBack(true))
            else -> result.notImplemented()
        }
    }

    private fun <T> inBackground(result: MethodChannel.Result, work: () -> T) {
        worker.execute {
            val answer = runCatching(work)
            main.post { answer.fold({ result.success(it) }, { result.error("share", it.message ?: it.toString(), null) }) }
        }
    }

    @Suppress("DEPRECATION")
    private fun stream(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else intent.getParcelableExtra(Intent.EXTRA_STREAM)

    @Suppress("DEPRECATION")
    private fun streams(intent: Intent): List<Uri> =
        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        else intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM))?.filterNotNull().orEmpty()

    /**
     * The same file in the phone's media store, when the app that shares gives an address of its
     * own (Google Photos): by name and size, if exactly one fits and the app may see it. There the
     * file has its place and the id the backup knows it by.
     */
    private fun inMediaStore(uri: Uri): Uri? = runCatching {
        if (uri.authority == MediaStore.AUTHORITY || Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val (name, size) = resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use { c ->
            if (c.moveToFirst() && !c.isNull(0) && c.getLong(1) > 0) c.getString(0) to c.getLong(1) else null
        } ?: return null
        val video = resolver.getType(uri)?.startsWith("video/") ?: return null
        val store = if (video) MediaStore.Video.Media.EXTERNAL_CONTENT_URI else MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val where = "${MediaStore.MediaColumns.DISPLAY_NAME} = ? AND ${MediaStore.MediaColumns.SIZE} = ?"
        resolver.query(store, arrayOf(MediaStore.MediaColumns._ID), where, arrayOf(name, size.toString()), null)?.use { c ->
            if (c.count == 1 && c.moveToFirst()) ContentUris.withAppendedId(store, c.getLong(0)) else null
        }
    }.getOrNull()

    private fun describe(uri: Uri): Map<String, Any?> {
        var name: String? = null
        var taken: Long? = null
        var modified: Long? = null
        // Other apps' providers answer with what they know; a column they do not have is left out.
        runCatching {
            resolver.query(uri, null, null, null, null)?.use { c ->
                if (!c.moveToFirst()) return@use
                fun column(n: String) = c.getColumnIndex(n).takeIf { it >= 0 && !c.isNull(it) }
                name = column(MediaStore.MediaColumns.DISPLAY_NAME)?.let(c::getString)
                // The same date the backup uses (photo_manager), so that both choose the same folder.
                taken = column("datetaken")?.let(c::getLong)?.takeIf { it > 0 }
                    ?: column(MediaStore.MediaColumns.DATE_ADDED)?.let(c::getLong)?.takeIf { it > 0 }?.times(1000)
                modified = column(MediaStore.MediaColumns.DATE_MODIFIED)?.let(c::getLong)
            }
        }
        return mapOf(
            "uri" to uri.toString(),
            "name" to name,
            "mime" to runCatching { resolver.getType(uri) }.getOrNull(),
            "taken" to taken,
            "modified" to modified,
        )
    }

    private fun thumb(uri: Uri): ByteArray? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val out = ByteArrayOutputStream()
        resolver.loadThumbnail(uri, Size(256, 256), null).compress(Bitmap.CompressFormat.JPEG, 85, out)
        return out.toByteArray()
    }

    private fun copy(uri: Uri, to: File) {
        val input = original(uri) ?: resolver.openInputStream(uri) ?: throw IllegalStateException("cannot read $uri")
        input.use { i -> to.outputStream().use { o -> i.copyTo(o, 1 shl 16) } }
    }

    /**
     * The unchanged file from the phone's media store. Android blanks the place out of what other
     * apps read unless they ask for the original and may see places; null when it is not to be had.
     */
    private fun original(uri: Uri) =
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q || uri.authority != MediaStore.AUTHORITY) null
        else runCatching { resolver.openInputStream(MediaStore.setRequireOriginal(uri)) }.getOrNull()
}
