package com.photorack.app

import android.Manifest
import android.app.Activity
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The permission to read where photos were taken. Without it Android blanks the place (and other
 * XMP data) out of every photo the app reads, also when it may read all of them, so photos would
 * reach the server without their place. After access to the photos was given Android usually
 * grants it without asking.
 */
class MediaLocation(private val activity: Activity, messenger: BinaryMessenger) {
    private val waiting = mutableListOf<MethodChannel.Result>()

    init {
        MethodChannel(messenger, "photorack/gallery").setMethodCallHandler { call, result ->
            when (call.method) {
                "askLocation" -> ask(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun granted() = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
        activity.checkSelfPermission(PERMISSION) == PackageManager.PERMISSION_GRANTED

    private fun ask(result: MethodChannel.Result) {
        if (granted()) return result.success(true)
        waiting += result
        if (waiting.size == 1) activity.requestPermissions(arrayOf(PERMISSION), REQUEST)
    }

    /** True when the answer was to this class's question. */
    fun answered(requestCode: Int): Boolean {
        if (requestCode != REQUEST) return false
        val open = waiting.toList()
        waiting.clear()
        open.forEach { it.success(granted()) }
        return true
    }

    private companion object {
        const val PERMISSION = Manifest.permission.ACCESS_MEDIA_LOCATION
        const val REQUEST = 7411
    }
}
