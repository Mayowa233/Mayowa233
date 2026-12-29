package com.maletemarketplace.malete_marketplace

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.util.Log
import org.json.JSONObject

/** What this app remembers for itself. The rest is kept by lib/logic/store.dart. */
object Memory {
    private fun own(c: Context): SharedPreferences = c.getSharedPreferences("malete_phone", Context.MODE_PRIVATE)
    private fun app(c: Context): SharedPreferences =
        c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    /** Proves who is logged in. */
    fun pass(c: Context): String? = app(c).getString("flutter.malete.pass", null)?.takeIf { it.isNotEmpty() }

    /** Kept at once, because the app may be about to close. */
    fun pass(c: Context, v: String) { app(c).edit().putString("flutter.malete.pass", v).commit() }

    /** Every way to our server that the app knows of. */
    fun roads(c: Context) = Roads.Way(app(c).getString("flutter.malete.roads", null))

    fun duty(c: Context): String = own(c).getString("duty", "none") ?: "none"
    fun duty(c: Context, v: String) = own(c).edit().putString("duty", v).apply()

    /** The last alert that was shown, and whose it was. */
    fun last(c: Context): Long =
        if (own(c).getString("whose", null) == pass(c)) own(c).getLong("last", 0) else 0

    fun last(c: Context, v: Long, pass: String) = own(c).edit().putLong("last", v).putString("whose", pass).apply()

    /** How loud the phone's alarm was before we rang, or -1. Kept, in case the phone stops us while ringing. */
    fun volume(c: Context): Int = own(c).getInt("volume", -1)
    fun volume(c: Context, v: Int) = own(c).edit().putInt("volume", v).apply()
}

/** Something that happened, as the server tells it. */
class Bell(j: JSONObject) {
    val id = j.getLong("id")
    val kind: String = j.optString("kind", "order")
    val title: String = j.optString("title")
    val body: String = j.optString("body")
    val url: String = j.optString("url")
    val order = j.optLong("order")

    /** One notification for each order or chat, so a newer one takes the place of the old. */
    val tag: String get() = if (order > 0) "$kind-$order" else url
}

/** How each kind of alert sounds. [loud] is how much of the phone's alarm volume it needs at least, out of 10. */
class Tone(val raw: Int, val rings: Boolean, val forMs: Long = 0, val times: Int = 1) {
    val loud get() = if (rings) 9 else 6
}

object Tones {
    /**
     * All of them are heard on silent and vibrate too. The ones that ring are as loud as an alarm, and new work
     * repeats until someone answers. The others play once.
     */
    private val all = mapOf(
        "market" to Tone(R.raw.market, true, forMs = 60_000),
        "food" to Tone(R.raw.food, true, forMs = 60_000),
        "pickup" to Tone(R.raw.pickup, true, forMs = 30_000),
        "door" to Tone(R.raw.door, true, times = 3),
        "hurry" to Tone(R.raw.hurry, true, times = 3),
        "problem" to Tone(R.raw.problem, true, times = 2),
        "message" to Tone(R.raw.message, false),
        "order" to Tone(R.raw.order, false),
        "money" to Tone(R.raw.money, false),
    )

    fun of(kind: String) = all[kind] ?: all.getValue("order")
}

/** Plays the alerts. Everything here happens on the main thread. */
object Ringer {
    private const val GAP = 1_800L
    private const val TAG = "Malete"
    private val main = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null
    private var tone: Tone? = null
    private var until = 0L
    private var left = 0
    private var focus: AudioFocusRequest? = null

    /** The orders it's ringing for. It stops when nobody has to answer them any more. */
    private val orders = mutableSetOf<Long>()
    val ringing get() = tone != null

    fun ring(c: Context, kind: String, order: Long = 0) {
        val t = Tones.of(kind)
        val now = tone
        // New work isn't cut short by smaller news.
        if (now != null && now.forMs > 0 && t.forMs == 0L) return
        if (now === t && t.forMs > 0) {
            if (order > 0) orders += order
            until = SystemClock.elapsedRealtime() + t.forMs
            return
        }
        hush(c)
        if (t.forMs > 0 && order > 0) orders += order
        tone = t
        until = SystemClock.elapsedRealtime() + t.forMs
        left = t.times
        louder(c, t)
        play(c.applicationContext)
    }

    /** Plays one kind once, to hear what it's like. */
    fun taste(c: Context, kind: String) {
        val t = Tones.of(kind)
        hush(c)
        tone = Tone(t.raw, t.rings)
        left = 1
        louder(c, t)
        play(c.applicationContext)
    }

    /** The alarm's volume. The one for notifications is off on silent and vibrate, so nobody would hear it. */
    private val sound = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_ALARM)
        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
        .build()

    private fun play(c: Context) {
        val t = tone ?: return
        left--
        try {
            val file = c.resources.openRawResourceFd(t.raw)
            player = MediaPlayer().apply {
                setAudioAttributes(sound)
                file.use { setDataSource(it.fileDescriptor, it.startOffset, it.length) }
                setOnCompletionListener { again(c) }
                setOnErrorListener { _, _, _ -> hush(c); true }
                prepare()
                start()
            }
            if (t.rings) shake(c)
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't play the alert", e)
            hush(c)
        }
    }

    private fun again(c: Context) {
        player?.release()
        player = null
        val t = tone ?: return
        val more = if (t.forMs > 0) SystemClock.elapsedRealtime() < until else left > 0
        if (more) main.postDelayed(next(c), GAP) else hush(c)
    }

    private var waiting: Runnable? = null
    private fun next(c: Context) = Runnable { play(c) }.also { waiting = it }

    /** Somebody answered, or the order is gone. */
    fun only(c: Context, still: Set<Long>) {
        if (orders.isEmpty()) return
        orders.retainAll(still)
        if (orders.isEmpty()) hush(c)
    }

    fun hush(c: Context) {
        waiting?.let { main.removeCallbacks(it) }
        waiting = null
        player?.run {
            setOnCompletionListener(null)
            try {
                stop()
            } catch (_: IllegalStateException) {
                // It hadn't started.
            }
            release()
        }
        player = null
        tone = null
        orders.clear()
        shaker(c)?.cancel()
        quieter(c)
    }

    private fun shaker(c: Context) = c.getSystemService(Vibrator::class.java)?.takeIf { it.hasVibrator() }

    private fun shake(c: Context) {
        val beat = longArrayOf(0, 450, 200, 450, 200, 700)
        val v = shaker(c) ?: return
        val alarm = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM).build()
        @Suppress("DEPRECATION")
        if (Build.VERSION.SDK_INT >= 26) v.vibrate(VibrationEffect.createWaveform(beat, -1), alarm)
        else v.vibrate(beat, -1, alarm)
    }

    private fun audio(c: Context) = c.getSystemService(AudioManager::class.java)

    /** Turns the alarm sound up while it rings, if it was turned down. */
    private fun louder(c: Context, t: Tone) {
        val a = audio(c)
        try {
            val was = a.getStreamVolume(AudioManager.STREAM_ALARM)
            val want = a.getStreamMaxVolume(AudioManager.STREAM_ALARM) * t.loud / 10
            if (was < want) {
                if (Memory.volume(c) < 0) Memory.volume(c, was)
                a.setStreamVolume(AudioManager.STREAM_ALARM, want, 0)
            }
        } catch (e: SecurityException) {
            Log.w(TAG, "The volume can't be changed now", e)
        }
        if (Build.VERSION.SDK_INT >= 26) {
            // Music stops while it rings, and only gets quieter for a moment for the others.
            val gain = if (t.rings) AudioManager.AUDIOFOCUS_GAIN_TRANSIENT else AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK
            focus = AudioFocusRequest.Builder(gain)
                .setAudioAttributes(sound)
                .setOnAudioFocusChangeListener { }
                .build()
                .also { a.requestAudioFocus(it) }
        }
    }

    /** Puts the volume back. Called when the app starts too, in case it was stopped while ringing. */
    fun quieter(c: Context) {
        val a = audio(c)
        val was = Memory.volume(c)
        if (was >= 0) {
            try {
                a.setStreamVolume(AudioManager.STREAM_ALARM, was, 0)
            } catch (_: SecurityException) {
                // It stays as it is.
            }
            Memory.volume(c, -1)
        }
        if (Build.VERSION.SDK_INT >= 26) focus?.let { a.abandonAudioFocusRequest(it) }
        focus = null
    }
}

/** What's shown at the top of the phone. */
object Notices {
    const val LISTENING = 1
    private const val LOUD = "loud"
    private const val QUIET = "listening"

    private fun manager(c: Context) = c.getSystemService(NotificationManager::class.java)

    fun prepare(c: Context) {
        if (Build.VERSION.SDK_INT < 26) return
        fun channel(id: String, name: String, importance: Int, then: NotificationChannel.() -> Unit) =
            manager(c).createNotificationChannel(NotificationChannel(id, name, importance).apply(then))

        // The ringer makes every sound. A sound that belongs to a channel can't be changed later, isn't heard on
        // silent, and is lost when an update moves the file, so the channels that had one are replaced.
        for (old in listOf("message", "order", "money")) manager(c).deleteNotificationChannel(old)
        channel(LOUD, "New orders and deliveries", NotificationManager.IMPORTANCE_HIGH) {
            setSound(null, null)
            enableVibration(false)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        for ((kind, name) in listOf("message" to "Messages", "order" to "Order news", "money" to "Money")) {
            channel("$kind-news", name, NotificationManager.IMPORTANCE_HIGH) {
                setSound(null, null)
                enableVibration(true)
            }
        }
        channel(QUIET, "Waiting for orders", NotificationManager.IMPORTANCE_LOW) { setShowBadge(false) }
    }

    private fun channelOf(kind: String) =
        if (Tones.of(kind).rings) LOUD else if (kind == "message" || kind == "money") "$kind-news" else "order-news"

    /** False when the person turned off this kind of notification in the phone's settings, or asked not to be disturbed. */
    fun heard(c: Context, kind: String): Boolean {
        val m = manager(c)
        if (!m.areNotificationsEnabled()) return false
        if (Build.VERSION.SDK_INT >= 26) {
            val on = m.getNotificationChannel(channelOf(kind))?.importance ?: NotificationManager.IMPORTANCE_HIGH
            if (on < NotificationManager.IMPORTANCE_DEFAULT) return false
        }
        // Before Android 9, silent and "do not disturb" are the same thing.
        return Tones.of(kind).rings || Build.VERSION.SDK_INT < 28 ||
            m.currentInterruptionFilter <= NotificationManager.INTERRUPTION_FILTER_ALL
    }

    private fun builder(c: Context, channel: String) =
        @Suppress("DEPRECATION")
        (if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, channel) else Notification.Builder(c))
            .setSmallIcon(R.drawable.logo_mono)
            .setColor(c.getColor(R.color.icon))

    /** Opens the app at one of its pages. */
    private fun open(c: Context, url: String): PendingIntent = PendingIntent.getActivity(
        c,
        url.hashCode(),
        Intent(c, MainActivity::class.java)
            .setAction(Intent.ACTION_VIEW)
            .setData(Uri.parse("malete:/$url"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun hush(c: Context): PendingIntent = PendingIntent.getBroadcast(
        c,
        0,
        Intent(c, WakeReceiver::class.java).setAction(WakeReceiver.HUSH),
        PendingIntent.FLAG_IMMUTABLE,
    )

    fun show(c: Context, b: Bell) {
        val t = Tones.of(b.kind)
        val n = builder(c, channelOf(b.kind))
            .setContentTitle(b.title)
            .setContentText(b.body)
            .setStyle(Notification.BigTextStyle().bigText(b.body))
            .setContentIntent(open(c, b.url))
            .setAutoCancel(true)
            .setShowWhen(true)
        if (t.rings) n.setCategory(Notification.CATEGORY_ALARM).setDeleteIntent(hush(c))
        if (Build.VERSION.SDK_INT < 26) {
            @Suppress("DEPRECATION")
            n.setPriority(Notification.PRIORITY_MAX)
            @Suppress("DEPRECATION")
            n.setVibrate(if (t.rings) longArrayOf(0) else longArrayOf(0, 200, 120, 200))
        }
        manager(c).notify(b.tag, 2, n.build())
    }

    /** The one that stays while the app listens. */
    fun listening(c: Context, duty: String): Notification = builder(c, QUIET)
        .setContentTitle(
            when (duty) {
                "biker" -> "Waiting for deliveries"
                "seller" -> "Waiting for orders"
                else -> "Waiting for news"
            },
        )
        .setContentIntent(open(c, ""))
        .setOngoing(true)
        .setShowWhen(false)
        .build()

    fun allowed(c: Context): Boolean = manager(c).areNotificationsEnabled()

    /** An order somebody answered isn't news any more. */
    fun drop(c: Context, still: Set<Long>) {
        for (n in manager(c).activeNotifications) {
            val tag = n.tag ?: continue
            val (kind, order) = tag.split("-").takeIf { it.size == 2 } ?: continue
            if (Tones.of(kind).forMs > 0 && order.toLongOrNull()?.let { it !in still } == true) manager(c).cancel(tag, n.id)
        }
    }

    fun clear(c: Context) {
        for (n in manager(c).activeNotifications) if (n.tag != null) manager(c).cancel(n.tag, n.id)
    }
}
