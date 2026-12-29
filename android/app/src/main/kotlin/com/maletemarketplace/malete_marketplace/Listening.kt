package com.maletemarketplace.malete_marketplace

import android.app.Service
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.ConnectivityManager
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.util.Log
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

private const val TAG = "Malete"

/** Our website. A build for testing can use another. */
val SITE: String = BuildConfig.SITE

/**
 * Asks the server what's new. Every few seconds while the app is open or someone is on duty,
 * and otherwise once in a while.
 */
object Ears {
    /** The app is on screen. */
    @Volatile var visible = false

    /** [ListenService] is running, so the phone lets us work with the screen off. */
    @Volatile var working = false

    /** Tells the open app that something happened. */
    @Volatile var onNews: (() -> Unit)? = null

    private val main = Handler(Looper.getMainLooper())
    private val thread by lazy { HandlerThread("malete-ears").apply { start() } }
    private val worker by lazy { Handler(thread.looper) }
    private var lock: PowerManager.WakeLock? = null
    private var misses = 0

    /** Starts listening, or listens now if it already was. */
    fun wake(c: Context) {
        val app = c.applicationContext
        worker.removeCallbacksAndMessages(null)
        worker.post { round(app) }
    }

    private fun round(c: Context) {
        if (!visible && !working) return rest()
        stayAwake(c)
        val every = ask(c)
        if (every == null) {
            // Nobody is logged in.
            rest()
            main.post { ListenService.stop(c) }
            return
        }
        // With the screen off a seller has an hour to answer, so half a minute more is fine.
        val pause = if (misses > 0) minOf(5L * misses, 30) else if (visible || every < 10) every else maxOf(every, 30)
        worker.postDelayed({ round(c) }, pause * 1000)
    }

    /** One question. Gives back how many seconds to wait, or null when nobody is logged in. */
    fun ask(c: Context): Long? {
        val pass = Memory.pass(c) ?: return null
        val after = Memory.last(c)
        try {
            val r = fetch(c, "/api/ring?after=$after", mapOf("Cookie" to "malete=$pass", "User-Agent" to "MaleteApp/1 (Android)", "Accept" to "application/json"))
            // Only our server says it like this. A Wi-Fi's own page can answer 401 too.
            if (r.code == 401 && r.text.contains("\"error\"")) return null
            if (r.code != 200) throw IOException("The server said ${r.code}")
            val j = JSONObject(r.text)
            misses = 0
            val bells = j.getJSONArray("bells").let { a -> List(a.length()) { Bell(a.getJSONObject(it)) } }
            val still = j.getJSONArray("ringing").let { a -> List(a.length()) { a.getLong(it) } }.toSet()
            Memory.last(c, j.getLong("last"), pass)
            val duty = j.optString("duty")
            main.post {
                tell(c, bells.filter { it.id > after }, still)
                // An order moved on, or a shop closed, with the app away. On screen, the app decides.
                if (!visible && duty.isNotEmpty() && duty != Memory.duty(c)) ListenService.set(c, duty)
            }
            return j.optLong("every", 25)
        } catch (e: Exception) {
            // No network, or a page that isn't ours, such as the log in page of a Wi-Fi.
            misses++
            Log.i(TAG, "Couldn't ask for news: ${e.message}")
            return 25
        }
    }

    /** Until when the usual way isn't tried, because another one got through and it didn't. */
    private var detour = 0L

    private fun fetch(c: Context, path: String, headers: Map<String, String>): Roads.Reply {
        val now = SystemClock.elapsedRealtime()
        try {
            if (now < detour) throw IOException("Another way works")
            val line = URL(SITE + path).openConnection() as HttpURLConnection
            try {
                line.connectTimeout = 10_000
                line.readTimeout = 12_000
                headers.forEach(line::setRequestProperty)
                val code = line.responseCode
                val from = if (code < 400) line.inputStream else line.errorStream
                return Roads.Reply(code, from?.bufferedReader()?.use { it.readText() }.orEmpty())
            } finally {
                line.disconnect()
            }
        } catch (e: IOException) {
            val all = Memory.roads(c).all.take(3)
            if (!SITE.startsWith("https") || all.isEmpty() || c.getSystemService(ConnectivityManager::class.java).activeNetwork == null) throw e
            detour = 0
            val r = Roads.get(URL(SITE).host, path, headers, all)
            detour = now + 10 * 60_000
            return r
        }
    }

    private fun tell(c: Context, bells: List<Bell>, still: Set<Long>) {
        Ringer.only(c, still)
        Notices.drop(c, still)
        for (b in bells) {
            val t = Tones.of(b.kind)
            // Somebody else was quicker.
            if (t.forMs > 0 && b.order > 0 && b.order !in still) continue
            // On screen, the app itself shows the smaller news.
            if (t.rings || !visible) Notices.show(c, b)
            // Someone looking at the app hears it whatever the phone's settings say about notifications.
            if (t.rings || visible || Notices.heard(c, b.kind)) Ringer.ring(c, b.kind, b.order)
        }
        if (bells.isNotEmpty()) onNews?.invoke()
    }

    /** A phone in a pocket sleeps between two questions unless it's asked not to. */
    private fun stayAwake(c: Context) {
        if (!working) return
        val l = lock ?: c.getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "malete:listening")
            .apply { setReferenceCounted(false) }
            .also { lock = it }
        l.acquire(90_000)
    }

    private fun rest() {
        lock?.let { if (it.isHeld) it.release() }
    }
}

/** Keeps listening with the app closed, for a seller who's open, a biker at work, or a buyer whose order is coming. */
class ListenService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val duty = Memory.duty(this)
        val notice = Notices.listening(this, duty)
        // Said even when there's nothing to do: the phone insists on it once the service was asked for.
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(Notices.LISTENING, notice, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(Notices.LISTENING, notice)
        }
        if (duty == "none" || Memory.pass(this) == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        Ears.working = true
        Ears.wake(this)
        return START_STICKY
    }

    override fun onDestroy() {
        Ears.working = false
        super.onDestroy()
    }

    companion object {
        /** False when the phone doesn't allow it now, as it may with the app closed. */
        fun start(c: Context): Boolean = try {
            val i = Intent(c, ListenService::class.java)
            if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            true
        } catch (e: IllegalStateException) {
            Log.i(TAG, "Can't listen now: ${e.message}")
            false
        }

        fun stop(c: Context) {
            c.stopService(Intent(c, ListenService::class.java))
        }

        fun set(c: Context, duty: String) {
            Memory.duty(c, duty)
            if (duty == "none") stop(c) else start(c)
        }
    }
}

/** Every quarter of an hour the phone lets us look, even if it stopped everything else. */
class CheckJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        if (Memory.pass(this) == null) return false
        if (!Ears.working && Memory.duty(this) != "none" && ListenService.start(this)) return false
        if (Ears.working || Ears.visible) return false
        Thread {
            Ears.ask(this)
            jobFinished(params, false)
        }.start()
        return true
    }

    override fun onStopJob(params: JobParameters) = false

    companion object {
        fun plan(c: Context) {
            val jobs = c.getSystemService(JobScheduler::class.java)
            if (jobs.allPendingJobs.any { it.id == 7 }) return
            jobs.schedule(
                JobInfo.Builder(7, ComponentName(c, CheckJob::class.java))
                    .setPeriodic(15 * 60_000L)
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .setPersisted(true)
                    .build(),
            )
        }
    }
}

/** The phone was turned on, the app was updated, or an alert was swiped away. */
class WakeReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        when (i.action) {
            HUSH -> Ringer.hush(c)
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
                Ringer.quieter(c)
                Notices.prepare(c)
                if (Memory.pass(c) != null && Memory.duty(c) != "none") ListenService.start(c)
            }
        }
    }

    companion object {
        const val HUSH = "com.maletemarketplace.HUSH"
    }
}
