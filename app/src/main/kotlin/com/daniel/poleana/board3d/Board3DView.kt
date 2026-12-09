package com.daniel.poleana.board3d

import android.annotation.SuppressLint
import android.graphics.Color
import android.os.Handler
import android.os.Looper
import android.view.MotionEvent
import android.view.ViewGroup
import android.webkit.JavascriptInterface
import android.webkit.RenderProcessGoneDetail
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.delay
import kotlinx.coroutines.withTimeoutOrNull
import org.json.JSONObject
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicInteger

class Board3DController {
    internal var webView: WebView? = null
    var ready by mutableStateOf(false)
        internal set

    private val nextId = AtomicInteger(1)
    private val pending = ConcurrentHashMap<Int, CompletableDeferred<Unit>>()
    private val mainHandler = Handler(Looper.getMainLooper())

    fun send(msg: JSONObject) {
        val web = webView ?: return
        if (!ready) return
        val js = jsCallFor(msg)
        mainHandler.post {
            if (webView === web && ready) {
                web.evaluateJavascript(js, null)
            }
        }
    }

    suspend fun animate(build: (Int) -> JSONObject) {
        val web = webView ?: return
        if (!ready) return
        val id = nextId.getAndIncrement()
        val deferred = CompletableDeferred<Unit>()
        pending[id] = deferred
        send(build(id))
        withTimeoutOrNull(6000L) {
            deferred.await()
        }
        pending.remove(id)
    }

    internal fun complete(id: Int) {
        pending.remove(id)?.complete(Unit)
    }

    internal fun reset() {
        ready = false
        for (d in pending.values) {
            if (!d.isCompleted) d.complete(Unit)
        }
        pending.clear()
    }
}

private class PoleanaJsBridge(
    private val onMessage: (String) -> Unit
) {
    private val mainHandler = Handler(Looper.getMainLooper())

    @JavascriptInterface
    fun postMessage(message: String) {
        mainHandler.post { onMessage(message) }
    }
}

@SuppressLint("SetJavaScriptEnabled", "ClickableViewAccessibility")
@Composable
fun Board3DView(
    controller: Board3DController,
    onEvent: (BoardEvent) -> Unit,
    onUnavailable: (String) -> Unit,
    modifier: Modifier = Modifier
) {
    var failed by remember { mutableStateOf(false) }

    fun fail(reason: String) {
        if (failed) return
        failed = true
        controller.reset()
        onUnavailable(reason)
    }

    LaunchedEffect(controller) {
        controller.reset()
        delay(12_000L)
        if (!controller.ready && !failed) {
            fail("tiempo de carga agotado")
        }
    }

    DisposableEffect(controller) {
        onDispose {
            controller.reset()
            controller.webView?.let { wv ->
                wv.removeJavascriptInterface("PoleanaBridge")
                wv.destroy()
            }
            controller.webView = null
        }
    }

    AndroidView(
        modifier = modifier.testTag("board_3d_webview"),
        factory = { context ->
            WebView(context).apply {
                layoutParams = ViewGroup.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.MATCH_PARENT
                )
                setBackgroundColor(Color.parseColor("#071426"))
                settings.apply {
                    javaScriptEnabled = true
                    domStorageEnabled = true
                    allowFileAccess = true
                    @Suppress("DEPRECATION")
                    allowFileAccessFromFileURLs = true
                    mediaPlaybackRequiresUserGesture = false
                    cacheMode = WebSettings.LOAD_DEFAULT
                }
                setOnTouchListener { v, event ->
                    when (event.actionMasked) {
                        MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN ->
                            v.parent?.requestDisallowInterceptTouchEvent(true)
                        MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL ->
                            v.parent?.requestDisallowInterceptTouchEvent(false)
                    }
                    false
                }
                addJavascriptInterface(
                    PoleanaJsBridge { raw ->
                        val event = decodeBoardEvent(raw)
                        when (event) {
                            is BoardEvent.BoardReady -> {
                                controller.ready = true
                                onEvent(event)
                            }
                            is BoardEvent.BoardAnimDone -> {
                                controller.complete(event.id)
                            }
                            is BoardEvent.BoardError -> {
                                fail(event.reason)
                            }
                            else -> onEvent(event)
                        }
                    },
                    "PoleanaBridge"
                )
                webViewClient = object : WebViewClient() {
                    override fun onReceivedError(
                        view: WebView?,
                        request: WebResourceRequest?,
                        error: WebResourceError?
                    ) {
                        if (request?.isForMainFrame != false) {
                            fail("carga: ${error?.description ?: "error"}")
                        }
                    }

                    override fun onRenderProcessGone(
                        view: WebView?,
                        detail: RenderProcessGoneDetail?
                    ): Boolean {
                        fail("renderizado web detenido")
                        return true
                    }
                }
                controller.webView = this
                loadUrl("file:///android_asset/board3d/index.html")
            }
        }
    )
}
