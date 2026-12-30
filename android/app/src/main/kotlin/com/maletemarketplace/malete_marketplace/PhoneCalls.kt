package com.maletemarketplace.malete_marketplace

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

/** What the app asks the phone to do. lib/logic/phone.dart is the other end. */
class PhoneCalls(private val on: Activity, messenger: BinaryMessenger) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "malete/phone").also { it.setMethodCallHandler(this) }
    private var site: MethodChannel.Result? = null
    private var allow: MethodChannel.Result? = null
    private var couldExplain = false

    /** What to do once we know whether we may add to their photos. Only older phones ask. */
    private var keep: ((Boolean) -> Unit)? = null

    /** The page to start on. */
    var first: String? = null

    init {
        Notices.prepare(on)
        if (!Ringer.ringing) Ringer.quieter(on)
        CheckJob.plan(on)
        Ears.onNews = { channel.invokeMethod("bell", null) }
    }

    fun open(url: String) = channel.invokeMethod("open", url)

    fun close() {
        Ears.onNews = null
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "first" -> {
                result.success(first)
                first = null
            }
            "duty" -> {
                val duty = call.arguments as String
                if (duty == "none" && Memory.pass(on) == null) Notices.clear(on)
                ListenService.set(on, duty)
                if (Ears.visible) Ears.wake(on)
                result.success(null)
            }
            "awake" -> {
                Ears.visible = call.arguments == true
                if (Ears.visible) Ears.wake(on)
                result.success(null)
            }
            "hush" -> {
                Ringer.hush(on)
                result.success(null)
            }
            "try" -> {
                Ringer.taste(on, call.arguments as String)
                result.success(null)
            }
            "alerts" -> result.success(
                mapOf(
                    "allowed" to Notices.allowed(on),
                    "battery" to on.getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(on.packageName),
                    "maker" to "${Build.MANUFACTURER} ${Build.BRAND}",
                ),
            )
            "askAlerts" -> askAlerts(result)
            "askBattery" -> result.success(battery())
            "autostart" -> result.success(autostart())
            "settings" -> result.success(start(details()))
            "call" -> result.success(start(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", call.arguments as String, null))))
            "mail" -> result.success(
                start(
                    Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:${call.argument<String>("to")}?subject=${Uri.encode(call.argument("subject"))}")),
                ),
            )
            "web" -> result.success(start(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String))))
            "about" -> {
                val me = on.packageManager.getPackageInfo(on.packageName, 0)
                @Suppress("DEPRECATION")
                result.success(
                    mapOf(
                        "build" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) me.longVersionCode.toInt() else me.versionCode,
                        "version" to (me.versionName ?: ""),
                        "phone" to "${Build.MANUFACTURER} ${Build.MODEL}, Android ${Build.VERSION.RELEASE}",
                    ),
                )
            }
            "map" -> {
                val place = Uri.encode(call.arguments as String)
                result.success(
                    start(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=$place"))) ||
                        start(Intent(Intent.ACTION_VIEW, Uri.parse("https://www.google.com/maps/search/?api=1&query=$place"))),
                )
            }
            "site" -> {
                site?.success(null)
                site = result
                @Suppress("DEPRECATION")
                on.startActivityForResult(
                    Intent(on, SiteActivity::class.java)
                        .putExtra("path", call.argument<String>("path"))
                        .putExtra("pass", call.argument<String>("pass"))
                        .putExtra("title", call.argument<String>("title")),
                    SITE_CLOSED,
                )
            }
            "frames" -> {
                val path = call.argument<String>("path")!!
                val count = call.argument<Int>("count")!!
                Thread {
                    val got = frames(path, count)
                    on.runOnUiThread { result.success(got) }
                }.start()
            }
            "picture" -> {
                val png = call.argument<ByteArray>("png")!!
                val name = call.argument<String>("name")!!
                if (call.argument<Boolean>("share") == true) {
                    val words = call.argument<String>("words")
                    later(result, { Pictures.toSend(on, png, name) }) { start(Pictures.sending(it, words)) }
                } else if (Pictures.allowed(on)) {
                    later(result, { Pictures.keep(on, png, name) }) { it }
                } else {
                    keep?.invoke(false)
                    keep = { yes -> if (yes) later(result, { Pictures.keep(on, png, name) }) { it } else result.success(false) }
                    on.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), PHOTOS)
                }
            }
            else -> result.notImplemented()
        }
    }

    /** Does [work] away from the screen, and answers with what [then] says about it. False if it didn't work. */
    private fun <T : Any> later(result: MethodChannel.Result, work: () -> T?, then: (T) -> Boolean) {
        Thread {
            val got = try {
                work()
            } catch (_: Exception) {
                // No room on the phone, most likely.
                null
            }
            on.runOnUiThread { result.success(got != null && then(got)) }
        }.start()
    }

    private fun start(i: Intent): Boolean = try {
        on.startActivity(i)
        true
    } catch (_: ActivityNotFoundException) {
        false
    } catch (_: SecurityException) {
        // Some makers keep their own pages to themselves.
        false
    }

    /** True if this was the answer to something asked here. */
    fun closed(code: Int, data: Intent?): Boolean {
        if (code != SITE_CLOSED) return false
        site?.success(mapOf("pass" to data?.getStringExtra("pass"), "go" to data?.getStringExtra("go")))
        site = null
        return true
    }

    private fun askAlerts(result: MethodChannel.Result) {
        if (Notices.allowed(on)) return result.success(true)
        if (Build.VERSION.SDK_INT < 33) {
            result.success(false)
            alertSettings()
            return
        }
        allow?.success(false)
        allow = result
        couldExplain = on.shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        on.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), ALERTS)
    }

    fun answered(code: Int, said: IntArray): Boolean {
        if (code == PHOTOS) {
            keep?.invoke(said.firstOrNull() == PackageManager.PERMISSION_GRANTED)
            keep = null
            return true
        }
        if (code != ALERTS) return false
        val yes = said.firstOrNull() == PackageManager.PERMISSION_GRANTED
        allow?.success(yes)
        allow = null
        // The phone doesn't ask any more after two times no. It can still be turned on by hand.
        if (Build.VERSION.SDK_INT >= 33 && !yes && !couldExplain &&
            !on.shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        ) {
            alertSettings()
        }
        return true
    }

    private fun alertSettings(): Boolean =
        (Build.VERSION.SDK_INT >= 26 &&
            start(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, on.packageName))) ||
            start(details())

    private fun details() =
        Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", on.packageName, null))

    @SuppressLint("BatteryLife")
    private fun battery(): Boolean =
        start(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.fromParts("package", on.packageName, null))) ||
            start(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))

    /** Each maker hides its list of apps that may start by themselves somewhere else. */
    private fun autostart(): Boolean {
        val pages = listOf(
            "com.transsion.phonemaster" to "com.cyin.himgr.autostart.AutoStartActivity",
            "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
            "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
            "com.oplus.safecenter" to "com.oplus.safecenter.permission.startup.StartupAppListActivity",
            "com.oppo.safe" to "com.oppo.safe.permission.startup.StartupAppListActivity",
            "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
            "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager",
            "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
            "com.oneplus.security" to "com.oneplus.security.chainlaunch.view.ChainLaunchAppListActivity",
        )
        return pages.any { (app, page) -> start(Intent().setComponent(ComponentName(app, page))) } || start(details())
    }

    /** Still pictures from a recording, spread evenly over it. */
    private fun frames(path: String, count: Int): List<String> {
        val film = MediaMetadataRetriever()
        try {
            film.setDataSource(path)
            val ms = film.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull() ?: return emptyList()
            return (0 until count).mapNotNull { i ->
                val at = ms * 1000 * (2 * i + 1) / (2 * count)
                val big = film.getFrameAtTime(at, MediaMetadataRetriever.OPTION_CLOSEST) ?: return@mapNotNull null
                val scale = minOf(1f, 720f / maxOf(big.width, big.height))
                val small = if (scale < 1f) {
                    Bitmap.createScaledBitmap(big, (big.width * scale).toInt(), (big.height * scale).toInt(), true)
                } else {
                    big
                }
                val out = ByteArrayOutputStream()
                small.compress(Bitmap.CompressFormat.JPEG, 78, out)
                Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
            }
        } catch (_: RuntimeException) {
            // Then there is no score, and the biker looks at the video.
            return emptyList()
        } finally {
            film.release()
        }
    }

    companion object {
        const val SITE_CLOSED = 4101
        const val ALERTS = 4102
        const val PHOTOS = 4103
    }
}
