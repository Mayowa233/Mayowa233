package com.maletemarketplace.malete_marketplace

import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import java.io.IOException
import java.io.InputStream
import java.net.InetAddress
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import javax.net.ssl.SSLSocket
import javax.net.ssl.SSLSocketFactory
import kotlin.concurrent.thread

/** The phone has seen for itself that this network gets to the internet. It doesn't once the data is finished. */
fun ConnectivityManager.works() = getNetworkCapabilities(activeNetwork)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED) != false

/**
 * Other ways to our server, for a network that can't find it or can't get to its usual address.
 * lib/logic/roads.dart does this for the app itself, and keeps the list of [Way]s on the phone.
 */
object Roads {
    /** What the app keeps: the addresses, and whether the first one is what got through when the usual way didn't. */
    class Way(kept: String?) {
        val detour = kept?.startsWith("!") == true
        val all: List<String> = kept.orEmpty().removePrefix("!").split(',').filter { IP.matches(it) }
    }

    private val IP = Regex("""\d{1,3}(\.\d{1,3}){3}""")

    class Reply(val code: Int, val text: String)

    /** Tests have their own. */
    var safe: SSLSocketFactory? = null
    var port = 443

    /** Asks [host] for a page, at each of [all] until one of them proves that it's ours and answers. */
    fun get(host: String, path: String, headers: Map<String, String>, all: List<String>, wait: Int = 8000): Reply {
        var why = IOException("No other way")
        for (a in all) {
            try {
                return open(a, wait).use { plain -> one(plain, host, path, headers) }
            } catch (e: IOException) {
                why = e
            }
        }
        throw why
    }

    fun open(address: String, wait: Int): Socket {
        val s = Socket()
        try {
            s.connect(InetSocketAddress(InetAddress.getByName(address), port), wait)
            s.soTimeout = wait
            return s
        } catch (e: IOException) {
            s.close()
            throw e
        }
    }

    private fun one(plain: Socket, host: String, path: String, headers: Map<String, String>): Reply {
        val maker = safe ?: SSLSocketFactory.getDefault() as SSLSocketFactory
        return (maker.createSocket(plain, host, port, true) as SSLSocket).use { s ->
            // The certificate has to be for our name, or nothing is sent.
            s.sslParameters = s.sslParameters.apply { endpointIdentificationAlgorithm = "HTTPS" }
            s.startHandshake()
            val lines = listOf("GET $path HTTP/1.1", "Host: $host", "Connection: close") + headers.map { "${it.key}: ${it.value}" }
            s.outputStream.write((lines.joinToString("\r\n") + "\r\n\r\n").toByteArray())
            s.outputStream.flush()
            read(s.inputStream.buffered())
        }
    }

    private fun read(from: InputStream): Reply {
        val code = line(from).split(' ').getOrNull(1)?.toIntOrNull() ?: throw IOException("Not an answer")
        val about = HashMap<String, String>()
        while (true) {
            val l = line(from).ifEmpty { break }
            about[l.substringBefore(':').trim().lowercase()] = l.substringAfter(':').trim()
        }
        val size = about["content-length"]?.toIntOrNull()
        val body = when {
            about["transfer-encoding"]?.lowercase() == "chunked" -> {
                var all = ByteArray(0)
                while (true) {
                    val n = line(from).substringBefore(';').trim().toIntOrNull(16) ?: throw IOException("Cut off")
                    if (n == 0) break
                    if (n > MOST || all.size > MOST) throw IOException("Too long")
                    all += some(from, n)
                    line(from)
                }
                all
            }
            size != null -> if (size in 0..MOST) some(from, size) else throw IOException("Too long")
            else -> from.readBytes()
        }
        return Reply(code, String(body))
    }

    private const val MOST = 2_000_000

    private fun some(from: InputStream, n: Int): ByteArray {
        val out = ByteArray(n)
        var at = 0
        while (at < n) {
            val got = from.read(out, at, n - at)
            if (got < 0) throw IOException("Cut off")
            at += got
        }
        return out
    }

    fun line(from: InputStream): String {
        val out = StringBuilder()
        while (true) {
            val c = from.read()
            if (c < 0) throw IOException("Cut off")
            if (c == '\n'.code) return out.toString().trimEnd('\r')
            if (out.length > 8000) throw IOException("Too long")
            out.append(c.toChar())
        }
    }
}

/**
 * Takes the website's pages another way: a small post office inside the phone. The page hands its line to us, still
 * sealed, and we carry it to the first of [all] that opens. The page itself checks that it's our server.
 */
class Detour(private val host: String, private val all: List<String>) {
    private val door = ServerSocket(0, 16, InetAddress.getByName("127.0.0.1"))
    val port: Int get() = door.localPort

    init {
        thread(isDaemon = true, name = "malete-detour") {
            while (true) {
                val s = try {
                    door.accept()
                } catch (_: IOException) {
                    break
                }
                thread(isDaemon = true) { carry(s) }
            }
        }
    }

    private fun carry(near: Socket) {
        var far: Socket? = null
        try {
            near.soTimeout = 15_000
            val from = near.getInputStream()
            val ask = Roads.line(from).split(' ')
            while (Roads.line(from).isNotEmpty()) Unit
            if (ask.size < 2 || ask[0] != "CONNECT" || ask[1] != "$host:443") {
                near.getOutputStream().write("HTTP/1.1 403 Forbidden\r\n\r\n".toByteArray())
                return
            }
            far = all.firstNotNullOfOrNull { a -> try { Roads.open(a, 5000) } catch (_: IOException) { null } }
            if (far == null) {
                near.getOutputStream().write("HTTP/1.1 502 Bad Gateway\r\n\r\n".toByteArray())
                return
            }
            near.getOutputStream().write("HTTP/1.1 200 OK\r\n\r\n".toByteArray())
            near.soTimeout = 0
            far.soTimeout = 0
            val there = far
            val up = thread(isDaemon = true) { pour(near, there) }
            pour(there, near)
            up.join()
        } catch (_: IOException) {
            // The page asks again.
        } finally {
            near.close()
            far?.close()
        }
    }

    private fun pour(from: Socket, to: Socket) {
        try {
            val some = ByteArray(16 * 1024)
            val out = to.getOutputStream()
            while (true) {
                val n = from.getInputStream().read(some)
                if (n < 0) break
                out.write(some, 0, n)
                out.flush()
            }
            to.shutdownOutput()
        } catch (_: IOException) {
            from.close()
            to.close()
        }
    }

    fun close() = door.close()
}
