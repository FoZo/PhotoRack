package com.photorack.app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity is required by BiometricPrompt (biometric_storage).
class MainActivity : FlutterFragmentActivity() {
    private var shares: ShareInbox? = null
    private var mediaLocation: MediaLocation? = null

    /** The intent that started the app, until the Flutter engine is there to take it. */
    private var first: Intent? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Opened again from the list of recent apps, Android repeats the share that started it.
        val repeated = savedInstanceState != null || intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (!repeated) first = intent
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        shares?.receive(intent)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (mediaLocation?.answered(requestCode) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        shares?.dispose()
        shares = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        shares = ShareInbox(this, flutterEngine.dartExecutor.binaryMessenger).also { it.receive(first) }
        first = null
        mediaLocation = MediaLocation(this, flutterEngine.dartExecutor.binaryMessenger)
        // Toggles FLAG_SECURE: blocks screenshots and hides the window in the recents switcher.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photorack/secure").setMethodCallHandler { call, result ->
            when (call.method) {
                "set" -> {
                    val on = call.arguments as? Boolean ?: false
                    runOnUiThread {
                        if (on) window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        else window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        // Why no TV is found (shown under the empty list of TVs).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photorack/cast").setMethodCallHandler { call, result ->
            when (call.method) {
                "probe" -> CastProbe.run(applicationContext) { result.success(it) }
                else -> result.notImplemented()
            }
        }
        // Battery optimization: Android (and Samsung's sleeping apps on top) stops or delays
        // apps in the background; the backup asks to be exempted. The system shows its own
        // dialog; on Samsung the app then counts as "Unrestricted".
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photorack/power").setMethodCallHandler { call, result ->
            val pm = getSystemService(POWER_SERVICE) as PowerManager
            when (call.method) {
                "isUnrestricted" -> result.success(
                    Build.VERSION.SDK_INT < Build.VERSION_CODES.M || pm.isIgnoringBatteryOptimizations(packageName)
                )
                "requestUnrestricted" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                "openAppSettings" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
