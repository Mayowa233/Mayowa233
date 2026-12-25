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
import android.net.Uri
import android.net.http.SslError
import android.os.Build
import android.os.Bundle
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

    private fun dp(n: Int) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, n.toFloat(), resources.displayMetrics).toInt()

    override fun onCreate(saved: Bundle?) {
        super.onCreate(saved)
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
            setPadding(dp(6), 0, dp(16), 0)
            addView(
                ImageView(context).apply {
                    setImageResource(R.drawable.back)
                    contentDescription = "Back to the app"
                    scaleType = ImageView.ScaleType.CENTER
                    setBackgroundResource(ripple.resourceId)
                    setOnClickListener { finish() }
                },
                LinearLayout.LayoutParams(dp(52), dp(56)),
            )
            addView(
                TextView(context).apply {
                    text = intent.getStringExtra("title") ?: "Malete Marketplace"
                    textSize = 19f
                    setTextColor(ink)
                    typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
                    maxLines = 1
                },
            )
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
            settings.userAgentString += " MaleteApp/1"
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
            intent.getStringExtra("pass")?.let { cookies.setCookie(SITE, "malete=$it; Path=/; HttpOnly; SameSite=Lax$safe") }
            web.loadUrl(SITE + (intent.getStringExtra("path") ?: "/"))
        }
    }

    private fun offline(page: Int, ink: Int) = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER
        setBackgroundColor(page)
        visibility = View.GONE
        why = TextView(context).apply {
            textSize = 22f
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
                    web?.reload()
                }
            },
            LinearLayout.LayoutParams(WRAP_CONTENT, dp(56)).apply { topMargin = dp(18) },
        )
    }

    @Deprecated("Older phones still ask this way")
    @Suppress("DEPRECATION")
    override fun onBackPressed() = back()

    private fun back() {
        val w = web
        if (w != null && w.canGoBack() && lost.visibility == View.GONE) w.goBack() else finish()
    }

    /** Whoever is logged in when this closes is logged in to the app. */
    private fun answer(go: String? = null) {
        val pass = cookies.getCookie(SITE)?.split(";")?.map { it.trim() }?.firstOrNull { it.startsWith("malete=") }
        setResult(RESULT_OK, Intent().putExtra("pass", pass?.substringAfter("=")).putExtra("go", go))
    }

    override fun finish() {
        if (web != null && intent.getStringExtra("go") == null) answer()
        super.finish()
    }

    override fun onDestroy() {
        files?.onReceiveValue(null)
        files = null
        web?.let {
            it.destroy()
            cookies.removeAllCookies(null)
        }
        web = null
        super.onDestroy()
    }

    private inner class Pages : WebViewClient() {
        override fun shouldOverrideUrlLoading(v: WebView, r: WebResourceRequest): Boolean {
            val u = r.url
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

        override fun onPageFinished(v: WebView, url: String) {
            bar.visibility = View.INVISIBLE
        }

        override fun onReceivedError(v: WebView, r: WebResourceRequest, e: WebResourceError) {
            if (r.isForMainFrame) stop("You’re not connected")
        }

        /** Mostly a phone with the wrong date, or a Wi-Fi that wants a log in first. */
        override fun onReceivedSslError(v: WebView, h: SslErrorHandler, e: SslError) {
            h.cancel()
            if (Uri.parse(e.url).host != Uri.parse(SITE).host) return
            val date = e.hasError(SslError.SSL_NOTYETVALID) || e.hasError(SslError.SSL_EXPIRED) || e.hasError(SslError.SSL_DATE_INVALID)
            stop(if (date) "Check the date on your phone" else "This connection isn’t safe. Try another network.")
        }

        private fun stop(text: String) {
            why.text = text
            lost.visibility = View.VISIBLE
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
    }
}
