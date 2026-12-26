package com.photorack.app

import android.content.Context
import android.content.pm.PackageManager
import android.net.nsd.NsdManager
import android.net.nsd.NsdServiceInfo
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.mediarouter.media.MediaRouter
import java.util.Collections

/**
 * One line that tells why no TV is found: the Android and Google Play services versions, whether
 * the app may use the local network, how many TVs answer on the network itself (mDNS) and how
 * many routes the system hands to the app. Nothing is sent anywhere; the list of TVs shows it.
 */
object CastProbe {
    private const val SERVICE = "_googlecast._tcp"
    private const val LISTEN_MS = 4000L

    fun run(context: Context, done: (String) -> Unit) {
        val found = Collections.synchronizedSet(mutableSetOf<String>())
        var error = ""
        val listener = object : NsdManager.DiscoveryListener {
            override fun onServiceFound(s: NsdServiceInfo) {
                found.add(s.serviceName ?: "?")
            }
            override fun onServiceLost(s: NsdServiceInfo) {}
            override fun onDiscoveryStarted(type: String) {}
            override fun onDiscoveryStopped(type: String) {}
            override fun onStartDiscoveryFailed(type: String, code: Int) {
                error = "!$code"
            }
            override fun onStopDiscoveryFailed(type: String, code: Int) {}
        }
        val nsd = context.getSystemService(Context.NSD_SERVICE) as? NsdManager
        try {
            nsd?.discoverServices(SERVICE, NsdManager.PROTOCOL_DNS_SD, listener)
        } catch (e: Exception) {
            error = "!${e.javaClass.simpleName}"
        }
        Handler(Looper.getMainLooper()).postDelayed({
            try {
                nsd?.stopServiceDiscovery(listener)
            } catch (_: Exception) {
                // it never started
            }
            val parts = listOf(
                "Android ${Build.VERSION.RELEASE} (${Build.VERSION.SDK_INT})",
                "Play services ${playServices(context)}",
                "LAN ${permission(context, "android.permission.ACCESS_LOCAL_NETWORK")}",
                "nearby ${permission(context, "android.permission.NEARBY_WIFI_DEVICES")}",
                "mDNS ${found.size}$error",
                "routes ${routes(context)}",
            )
            done(parts.joinToString(" · "))
        }, LISTEN_MS)
    }

    private fun playServices(context: Context): String = try {
        context.packageManager.getPackageInfo("com.google.android.gms", 0).versionName?.substringBefore(' ') ?: "?"
    } catch (_: Exception) {
        "-"
    }

    private fun permission(context: Context, name: String): String =
        if (context.checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED) "yes" else "no"

    /** Routes per provider, e.g. "android:1 gms:2". */
    private fun routes(context: Context): String = try {
        MediaRouter.getInstance(context.applicationContext).providers
            .joinToString(" ") { "${it.packageName.substringAfterLast('.')}:${it.routes.size}" }
            .ifEmpty { "0" }
    } catch (e: Exception) {
        "!${e.javaClass.simpleName}"
    }
}
