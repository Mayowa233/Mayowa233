package com.maletemarketplace.malete_marketplace

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Typeface
import android.net.ConnectivityManager
import android.net.Uri
import android.net.http.SslError
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.util.TypedValue
import android.view.Choreographer
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.webkit.CookieManager
import android.webkit.RenderProcessGoneDetail
import android.webkit.SslErrorHandler
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView
import android.window.OnBackInvokedDispatcher
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import androidx.webkit.ProxyConfig
import androidx.webkit.ProxyController
import androidx.webkit.WebViewFeature
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import com.google.android.libraries.identity.googleid.GoogleIdTokenParsingException
import org.json.JSONObject
import java.io.IOException

/**
 * A page of our website inside the app, for opening a shop and running it. Whoever is logged in to the app
 * is logged in here, and the other way round.
 */
class SiteActivity : Activity() {
    private var web: WebView? = null
    private lateinit var bar: ProgressBar
    private lateinit var lost: View
    private lateinit var why: TextView
    private var files: ValueCallback<Array<Uri>>? = null
    private var asked: WebChromeClient.FileChooserParams? = null
    private var photo: Uri? = null
    private val cookies: CookieManager get() = CookieManager.getInstance()

    /** The phone closed this page to save memory, and now it's back. */
    private var again = false

    /** A page has loaded, so the cookies say who is logged in. */
    private var ready = false

    /** Another way to our server, when this network can't get there the usual way. */
    private var detour: Detour? = null
    private val clock = Handler(Looper.getMainLooper())

    private fun dp(n: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, n.toFloat(), resources.displayMetrics).toInt()

    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
        again = saved != null
        val page = getColor(R.color.page)
        val ink = getColor(R.color.logo_back)
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(page)
        }
        if (Build.VERSION.SDK_INT >= 30) {
            window.setDecorFitsSystemWindows(false)
            root.setOnApplyWindowInsetsListener { v, all ->
                val i = all.getInsets(
                    WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout() or WindowInsets.Type.ime(),
                )
                v.setPadding(i.left, i.top, i.right, i.bottom)
                WindowInsets.CONSUMED
            }
        } else {
            root.fitsSystemWindows = true
        }

        val ripple = TypedValue().also { theme.resolveAttribute(android.R.attr.selectableItemBackgroundBorderless, it, true) }
        val top = LinearLayout(this).apply {
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(6), 0, dp(6), 0)
            fun icon(what: Int, says: String, tap: () -> Unit) = addView(
                ImageView(context).apply {
                    setImageResource(what)
                    contentDescription = says
                    scaleType = ImageView.ScaleType.CENTER
                    setBackgroundResource(ripple.resourceId)
                    setOnClickListener { tap() }
                },
                LinearLayout.LayoutParams(dp(52), dp(56)),
            )
            icon(R.drawable.back, "Back") { back() }
            addView(
                TextView(context).apply {
                    text = intent.getStringExtra("title") ?: "Malete Marketplace"
                    textSize = 19f
                    setTextColor(ink)
                    typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
                    maxLines = 1
                },
                LinearLayout.LayoutParams(0, WRAP_CONTENT, 1f),
            )
            icon(R.drawable.close, "Close") { finish() }
        }
        root.addView(top, LinearLayout.LayoutParams(MATCH_PARENT, dp(56)))
        bar = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            progressTintList = android.content.res.ColorStateList.valueOf(getColor(R.color.icon))
        }
        root.addView(bar, LinearLayout.LayoutParams(MATCH_PARENT, dp(3)))

        val stack = FrameLayout(this)
        root.addView(stack, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
        lost = offline(page, ink)
        stack.addView(lost, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        setContentView(root)

        if (Build.VERSION.SDK_INT >= 33) {
            onBackInvokedDispatcher.registerOnBackInvokedCallback(OnBackInvokedDispatcher.PRIORITY_DEFAULT) { back() }
        }

        // The phone needs a moment to get ready for the first website, so this page is shown before that.
        Choreographer.getInstance().postFrameCallback {
            stack.post { if (!isFinishing && !isDestroyed) open(stack, page) }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun open(stack: FrameLayout, page: Int) {
        val web = WebView(this).apply {
            setBackgroundColor(page)
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            // From 2 on, the website may ask us for Google.
            settings.userAgentString += " MaleteApp/2"
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            webViewClient = Pages()
            webChromeClient = Asks()
        }
        this.web = web
        stack.addView(web, 0, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))
        cookies.setAcceptCookie(true)
        // Starts clean, so someone who logged out in the app is logged out here.
        cookies.removeAllCookies {
            val safe = if (SITE.startsWith("https")) "; Secure" else ""
            // Opened again by the phone, after someone may have logged in here.
            val pass = if (again) Memory.pass(this) else intent.getStringExtra("pass")
            pass?.let { cookies.setCookie(SITE, "malete=$it; Path=/; HttpOnly; SameSite=Lax$safe") }
            val at = SITE + (intent.getStringExtra("path") ?: "/")
            // The app already knows that the usual way doesn't work here.
            if (!Memory.roads(this).detour || !around { web.loadUrl(at) }) {
                web.loadUrl(at)
            }
            hurry(at)
        }
    }

    /** Nobody looks at an empty page for long. After a while we try another way, and then we say so. */
    private fun hurry(at: String) {
        clock.removeCallbacksAndMessages(null)
        clock.postDelayed({
            val w = web ?: return@postDelayed
            if (detour == null && around { w.loadUrl(at) }) return@postDelayed hurry(at)
            w.stopLoading()
            stop(far())
        }, if (detour == null) 9_000 else 20_000)
    }

    /** Sends the pages another way from now on, then does [then]. False when this phone can't. */
    private fun around(then: () -> Unit): Boolean {
        val all = Memory.roads(this).all
        if (detour != null || all.isEmpty() || !SITE.startsWith("https") || !WebViewFeature.isFeatureSupported(WebViewFeature.PROXY_OVERRIDE)) return false
        val d = try {
            Detour(Uri.parse(SITE).host!!, all)
        } catch (_: IOException) {
            return false
        }
        detour = d
        ProxyController.getInstance().setProxyOverride(ProxyConfig.Builder().addProxyRule("127.0.0.1:${d.port}").build(), { runOnUiThread(it) }) {
            if (web != null) then()
        }
        return true
    }

    private fun far() = if (getSystemService(ConnectivityManager::class.java).works()) FAR else EMPTY

    private fun stop(text: String) {
        clock.removeCallbacksAndMessages(null)
        why.text = text
        lost.visibility = View.VISIBLE
    }

    private fun offline(page: Int, ink: Int) = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        setBackgroundColor(page)
        visibility = View.GONE
        why = TextView(context).apply {
            textSize = 19f
            setTextColor(ink)
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
            gravity = Gravity.CENTER
            setPadding(dp(28), 0, dp(28), 0)
        }
        addView(why)
        addView(
            TextView(context).apply {
                text = "Try again"
                textSize = 17f
                setTextColor(getColor(R.color.icon_front))
                typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
                gravity = Gravity.CENTER
                background = android.graphics.drawable.GradientDrawable().apply {
                    cornerRadius = dp(16).toFloat()
                    setColor(getColor(R.color.icon))
                }
                isClickable = true
                isFocusable = true
                setPadding(dp(34), 0, dp(34), 0)
                setOnClickListener {
                    lost.visibility = View.GONE
                    val w = web ?: return@setOnClickListener
                    val at = w.url?.takeIf { it.startsWith(SITE) } ?: (SITE + (intent.getStringExtra("path") ?: "/"))
                    if (!around { w.loadUrl(at) }) w.loadUrl(at)
                    hurry(at)
                }
            },
            LinearLayout.LayoutParams(WRAP_CONTENT, dp(56)).apply { topMargin = dp(18) },
        )
    }

    @Deprecated("Older phones still ask this way")
    @Suppress("DEPRECATION")
    override fun onBackPressed() = back()

    /** To the page before this one, or back to the app from the first. */
    private fun back() {
        val w = web
        val list = w?.copyBackForwardList()
        val now = list?.currentItem?.url
        if (w == null || now == null || lost.visibility == View.VISIBLE) return finish()
        // Something is open over the page, and Back only closes that.
        if (now.endsWith("#open") && w.canGoBack()) return w.goBack()
        val inside = !GETTING_IN.matches(path(now))
        val at = list.currentIndex
        val to = (at - 1 downTo 0).firstOrNull { i ->
            val url = list.getItemAtIndex(i).url
            url.substringBefore('#') != now.substringBefore('#') && !(inside && GETTING_IN.matches(path(url)))
        }
        if (to == null) finish() else w.goBackOrForward(to - at)
    }

    private fun path(url: String) = Uri.parse(url).path.orEmpty()

    /**
     * Lets them choose a Google account that's on the phone, and gives the page Google's word on who they are.
     * Google doesn't let web pages inside other apps ask this for themselves.
     */
    private fun google(client: String) {
        val ask = GetCredentialRequest.Builder().addCredentialOption(GetSignInWithGoogleOption.Builder(client).build()).build()
        CredentialManager.create(this).getCredentialAsync(
            this,
            ask,
            null,
            { runOnUiThread(it) },
            object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                override fun onResult(result: GetCredentialResponse) {
                    val c = result.credential
                    val token = try {
                        if (c is CustomCredential) GoogleIdTokenCredential.createFrom(c.data).idToken else null
                    } catch (_: GoogleIdTokenParsingException) {
                        null
                    }
                    tell(token, if (token == null) NO_GOOGLE else null)
                }

                // 16 is Google saying no, though it calls that changing your mind.
                override fun onError(e: GetCredentialException) =
                    tell(null, if (e is GetCredentialCancellationException && e.message?.contains("[16]") != true) null else NO_GOOGLE)
            },
        )
    }

    private fun tell(token: String?, wrong: String?) {
        val w = web ?: return
        if (Uri.parse(w.url ?: return).host != Uri.parse(SITE).host) return
        fun js(s: String?) = if (s == null) "null" else JSONObject.quote(s)
        w.evaluateJavascript("window.maleteGoogle && maleteGoogle(${js(token)}, ${js(wrong)})", null)
    }

    /** Whoever is logged in when this closes is logged in to the app. */
    private fun answer(go: String? = null) {
        setResult(RESULT_OK, Intent().putExtra("pass", pass()).putExtra("go", go))
    }

    private fun pass(): String? = cookies.getCookie(SITE)?.split(";")?.map { it.trim() }
        ?.firstOrNull { it.startsWith("malete=") }?.substringAfter("=")?.takeIf { it.isNotEmpty() }

    /** Keeps whoever logged in here, because people also leave the app without closing this page first. */
    private fun remember() {
        if (!ready) return
        val now = pass() ?: return
        if (now != Memory.pass(this)) Memory.pass(this, now)
    }

    override fun onPause() {
        remember()
        super.onPause()
    }

    override fun finish() {
        if (web != null && intent.getStringExtra("go") == null) answer()
        super.finish()
    }

    override fun onDestroy() {
        files?.onReceiveValue(null)
        files = null
        clock.removeCallbacksAndMessages(null)
        web?.let {
            it.destroy()
            cookies.removeAllCookies(null)
        }
        web = null
        detour?.let {
            ProxyController.getInstance().clearProxyOverride({ r -> r.run() }) {}
            it.close()
        }
        detour = null
        super.onDestroy()
    }

    private inner class Pages : WebViewClient() {
        override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean {
            val u = r.url
            if (u.scheme == "malete" && u.host == "google") {
                google(u.getQueryParameter("client") ?: return true)
                return true
            }
            if (u.scheme == "malete") {
                intent.putExtra("go", u.toString())
                answer(u.toString())
                finish()
                return true
            }
            if (u.host == Uri.parse(SITE).host) return false
            // Phone numbers, emails and other websites open where they belong.
            try {
                startActivity(Intent(Intent.ACTION_VIEW, u))
            } catch (_: ActivityNotFoundException) {
                // Nothing on this phone opens it.
            }
            return true
        }

        override fun onPageStarted(v: WebView, url: String, icon: Bitmap?) {
            bar.visibility = View.VISIBLE
        }

        /** Something is there to look at. */
        override fun onPageCommitVisible(v: WebView, url: String) = clock.removeCallbacksAndMessages(null)

        override fun onPageFinished(v: WebView, url: String) {
            bar.visibility = View.INVISIBLE
            ready = true
            remember()
        }

        /** Moving from page to page inside the website, such as after logging in. */
        override fun doUpdateVisitedHistory(v: WebView, url: String?, reload: Boolean) = remember()

        override fun onReceivedError(v: WebView, r: WebResourceRequest, e: WebResourceError) {
            if (!r.isForMainFrame) return
            val on = getSystemService(ConnectivityManager::class.java).activeNetwork != null
            val at = r.url.toString()
            if (on && around { v.loadUrl(at) }) hurry(at) else stop(if (on) far() else "You’re not connected")
        }

        /** Mostly a phone with the wrong date, or a Wi-Fi that wants a log in first. */
        override fun onReceivedSslError(v: WebView, h: SslErrorHandler, e: SslError) {
            h.cancel()
            if (Uri.parse(e.url).host != Uri.parse(SITE).host) return
            val date = e.hasError(SslError.SSL_NOTYETVALID) || e.hasError(SslError.SSL_EXPIRED) || e.hasError(SslError.SSL_DATE_INVALID)
            stop(if (date) "Check the date on your phone" else "This connection isn’t safe. Try another network.")
        }

        override fun onRenderProcessGone(v: WebView, d: RenderProcessGoneDetail): Boolean {
            finish()
            return true
        }
    }

    private inner class Asks : WebChromeClient() {
        override fun onProgressChanged(v: WebView, n: Int) {
            bar.progress = n
        }

        override fun onShowFileChooser(v: WebView, cb: ValueCallback<Array<Uri>>, p: FileChooserParams): Boolean {
            files?.onReceiveValue(null)
            files = cb
            asked = p
            val photos = p.acceptTypes.any { it.startsWith("image") }
            if (photos && Build.VERSION.SDK_INT >= 29 && checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA)
            } else {
                choose(photos)
            }
            return true
        }
    }

    override fun onRequestPermissionsResult(code: Int, names: Array<String>, said: IntArray) {
        super.onRequestPermissionsResult(code, names, said)
        if (code == CAMERA) choose(true)
    }

    /** The phone's photos, or a new one with the camera. */
    private fun choose(photos: Boolean) {
        val p = asked ?: return
        val pick = p.createIntent().apply {
            if (p.mode == WebChromeClient.FileChooserParams.MODE_OPEN_MULTIPLE) putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
        }
        val camera = if (photos) camera() else null
        val show = when {
            camera != null && p.isCaptureEnabled -> camera
            camera != null -> Intent.createChooser(pick, "Add a photo").putExtra(Intent.EXTRA_INITIAL_INTENTS, arrayOf(camera))
            else -> pick
        }
        try {
            startActivityForResult(show, FILES)
        } catch (_: ActivityNotFoundException) {
            files?.onReceiveValue(null)
            files = null
        }
    }

    private fun camera(): Intent? {
        if (Build.VERSION.SDK_INT < 29 || checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED) return null
        val at = contentResolver.insert(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
            ContentValues().apply { put(MediaStore.Images.Media.MIME_TYPE, "image/jpeg") },
        ) ?: return null
        photo = at
        return Intent(MediaStore.ACTION_IMAGE_CAPTURE)
            .putExtra(MediaStore.EXTRA_OUTPUT, at)
            .addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }

    @Deprecated("Enough for one question")
    override fun onActivityResult(code: Int, result: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(code, result, data)
        if (code != FILES) return
        val several = data?.clipData?.let { c -> Array(c.itemCount) { c.getItemAt(it).uri } }
        val chosen = several ?: data?.data?.let { arrayOf(it) }
        val taken = photo.takeIf { result == RESULT_OK && chosen == null }
        // An empty photo is left behind when the camera wasn't used.
        if (taken == null) photo?.let { contentResolver.delete(it, null, null) }
        photo = null
        files?.onReceiveValue(if (result == RESULT_OK) chosen ?: taken?.let { arrayOf(it) } else null)
        files = null
    }

    companion object {
        private const val FILES = 1
        private const val CAMERA = 2
        private const val NO_GOOGLE = "Google couldn’t sign you in. Use your email."

        private const val FAR = "Your network provider isn’t connecting to Malete. Switch to another network or turn on a VPN, then try again."
        private const val EMPTY = "You’re connected, but there’s no internet. Check your data balance or use another network."

        /** Nobody goes back to these once they're in. */
        private val GETTING_IN = Regex("/(signup|login|drive/join|drive/login)/?")
    }
}
