package com.maletemarketplace.malete_marketplace

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * The app. Also tells it whether the phone is connected: lib/logic/net.dart is the other end of that,
 * and [PhoneCalls] has the rest.
 */
class MainActivity : FlutterActivity() {
    private var phone: PhoneCalls? = null
    private val networks by lazy { getSystemService(ConnectivityManager::class.java) }
    private var watching: ConnectivityManager.NetworkCallback? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        phone = PhoneCalls(this, messenger).also { it.first = page(intent) }
        MethodChannel(messenger, "malete/net").setMethodCallHandler { call, result ->
            when (call.method) {
                "connected" -> result.success(connected())
                "switches" -> result.success(openSwitches())
                else -> result.notImplemented()
            }
        }
        EventChannel(messenger, "malete/net/news").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) = watch(events)
            override fun onCancel(arguments: Any?) = stopWatching()
        })
    }

    /** The page an alert or a link is about, or null when the app was simply opened. */
    private fun page(i: Intent?): String? {
        if (i?.data?.scheme != "malete") return null
        // Opened again from the list of recent apps, long after the alert.
        if (i.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return null
        Ringer.hush(this)
        return i.dataString!!.removePrefix("malete:/")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        page(intent)?.let { phone?.open(it) }
    }

    @Deprecated("Flutter's plugins use it too")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (phone?.closed(requestCode, data) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        if (phone?.answered(requestCode, grantResults) == true) return
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    /** Any of the volume buttons stops the ringing. */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val volume = event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN || event.keyCode == KeyEvent.KEYCODE_VOLUME_UP
        if (volume && Ringer.ringing) {
            Ringer.hush(this)
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    private fun connected(): Boolean {
        val now = networks.activeNetwork ?: return false
        return networks.getNetworkCapabilities(now)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true
    }

    private fun watch(events: EventChannel.EventSink) {
        stopWatching()
        val main = Handler(Looper.getMainLooper())
        // Going from Wi-Fi to mobile data loses one a moment before the other is there.
        val tell = Runnable { if (watching != null) events.success(connected()) }
        fun soon(wait: Long) {
            main.removeCallbacks(tell)
            main.postDelayed(tell, wait)
        }
        val callback = object : ConnectivityManager.NetworkCallback() {
            override fun onAvailable(network: Network) = soon(0)
            override fun onLost(network: Network) = soon(1200)
        }
        watching = callback
        networks.registerDefaultNetworkCallback(callback)
        soon(0)
    }

    private fun stopWatching() {
        watching?.let { networks.unregisterNetworkCallback(it) }
        watching = null
    }

    /** A panel over the app on newer phones, and the settings page on older ones. */
    private fun openSwitches(): Boolean {
        val pages = listOfNotNull(
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) Settings.Panel.ACTION_INTERNET_CONNECTIVITY else null,
            Settings.ACTION_WIRELESS_SETTINGS,
            Settings.ACTION_SETTINGS,
        )
        for (page in pages) {
            try {
                startActivity(Intent(page))
                return true
            } catch (_: ActivityNotFoundException) {
                // Try the next one.
            }
        }
        return false
    }

    override fun onDestroy() {
        stopWatching()
        phone?.close()
        super.onDestroy()
    }
}
