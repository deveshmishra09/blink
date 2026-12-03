package com.devzshx.blink

import android.content.Context
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Log
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager
import com.devzshx.blink.pigeon.OverlayCommand
import com.devzshx.blink.pigeon.OverlayHost
import com.devzshx.blink.pigeon.OverlayKind
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterSurfaceView
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineGroup
import io.flutter.embedding.engine.dart.DartExecutor
import org.json.JSONObject
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Shows the break overlay: a `TYPE_APPLICATION_OVERLAY` window hosting the
 * overlay engine (`overlayMain`), sized per phase (PRD FR-OVL-2, FR-OVL-4,
 * FR-OVL-5) and removed after the exit animation (FR-OVL-7).
 */
class OverlayController(
  private val context: Context,
  private val app: BlinkApplication,
  /** The window disappeared without a button (permission revoked). */
  private val onClosedExternally: () -> Unit,
) {
  private val windows = context.getSystemService(WindowManager::class.java)
  private val handler = Handler(Looper.getMainLooper())
  private var engine: FlutterEngine? = null
  private var view: FlutterView? = null
  private var removing = false
  private var current: OverlayCommand? = null
  private val forceRemove = Runnable { remove() }

  val isShowing: Boolean
    get() = view != null

  /** False when the overlay permission is missing (the caller falls back). */
  fun show(command: OverlayCommand): Boolean {
    if (!Settings.canDrawOverlays(context)) {
      Log.w(TAG, "Overlay permission missing, cannot show ${command.kind}")
      return false
    }
    handler.removeCallbacks(forceRemove)
    current = command
    val existing = view
    if (existing == null) {
      create(command)
    } else {
      windows.updateViewLayout(existing, params(command))
    }
    return true
  }

  /** A call started: take the window away, keep nothing (FR-ENG-24). */
  fun hide() {
    current = null
    remove()
  }

  /** The break is over: the overlay animates out, then reports closed(). */
  fun close() {
    if (view == null) return
    current = null
    handler.removeCallbacks(forceRemove)
    handler.postDelayed(forceRemove, CLOSE_TIMEOUT_MS)
  }

  private fun create(command: OverlayCommand) {
    val loader = FlutterInjector.instance().flutterLoader()
    val newEngine =
      app.engineGroup.createAndRunEngine(
        FlutterEngineGroup.Options(context)
          .setDartEntrypoint(
            DartExecutor.DartEntrypoint(
              loader.findAppBundlePath(),
              "package:blink/overlay_main.dart",
              "overlayMain",
            )
          )
      )
    val messenger = newEngine.dartExecutor.binaryMessenger
    OverlayHost.setUp(messenger, Host())
    app.hub.attachUi(messenger)
    val newView =
      // A transparent SurfaceView composites off the main thread, which all
      // engines in the process share.
      FlutterView(context, FlutterSurfaceView(context, true)).apply {
        attachToFlutterEngine(newEngine)
        addOnAttachStateChangeListener(
          object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) = Unit

            override fun onViewDetachedFromWindow(v: View) {
              if (!removing) {
                Log.w(TAG, "Overlay removed by the system")
                teardown()
                onClosedExternally()
              }
            }
          }
        )
      }
    engine = newEngine
    view = newView
    windows.addView(newView, params(command))
    newEngine.lifecycleChannel.appIsResumed()
  }

  private fun remove() {
    handler.removeCallbacks(forceRemove)
    val v = view ?: return
    removing = true
    windows.removeViewImmediate(v)
    removing = false
    teardown()
  }

  private fun teardown() {
    val e = engine ?: return
    val messenger = e.dartExecutor.binaryMessenger
    app.hub.detachUi(messenger)
    OverlayHost.setUp(messenger, null)
    view?.detachFromFlutterEngine()
    e.destroy()
    engine = null
    view = null
  }

  private fun params(command: OverlayCommand): WindowManager.LayoutParams {
    val density = context.resources.displayMetrics.density
    fun dp(value: Int) = (value * density).roundToInt()
    val (screenWidth, statusBar) = screen()
    val base =
      WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
        WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
        WindowManager.LayoutParams.FLAG_HARDWARE_ACCELERATED
    val params =
      when {
        command.kind == OverlayKind.STRIP -> {
          val session = JSONObject(command.sessionJson)
          val buttons =
            1 + (if (session.getBoolean("showSnooze")) 1 else 0) +
              (if (session.getBoolean("showSkip")) 1 else 0)
          val width = min(screenWidth - dp(32), dp(STRIP_WIDTHS[buttons - 1]))
          // The overlay stacks its buttons under the text in the same case.
          val narrow = width / density < NARROW_DP
          WindowManager.LayoutParams(
              width,
              dp(if (narrow) STRIP_HEIGHT_NARROW_DP else STRIP_HEIGHT_DP),
              WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
              base or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
              PixelFormat.TRANSLUCENT,
            )
            .apply {
              gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
              y = statusBar + dp(16)
            }
        }
        command.fullScreen ->
          WindowManager.LayoutParams(
              WindowManager.LayoutParams.MATCH_PARENT,
              WindowManager.LayoutParams.MATCH_PARENT,
              WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
              base or WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
              PixelFormat.TRANSLUCENT,
            )
            .apply {
              if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                layoutInDisplayCutoutMode =
                  WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
              } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                layoutInDisplayCutoutMode =
                  WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
              }
            }
        else ->
          WindowManager.LayoutParams(
              min(dp(CARD_WIDTH_DP), screenWidth - dp(32)),
              dp(CARD_HEIGHT_DP),
              WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
              base or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
              PixelFormat.TRANSLUCENT,
            )
            .apply { gravity = Gravity.CENTER }
      }
    params.title = "Blink break"
    return params
  }

  /**
   * Width in pixels and status bar height in pixels. Below API 30 there is
   * no public inset query for an overlay window; Android 8 to 10 status
   * bars are the standard 24 dp.
   */
  private fun screen(): Pair<Int, Int> {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
      val metrics = windows.currentWindowMetrics
      val top = metrics.windowInsets.getInsets(WindowInsets.Type.statusBars()).top
      return metrics.bounds.width() to top
    }
    val metrics = context.resources.displayMetrics
    return metrics.widthPixels to (LEGACY_STATUS_BAR_DP * metrics.density).roundToInt()
  }

  private inner class Host : OverlayHost {
    override fun current(): OverlayCommand? = this@OverlayController.current

    override fun closed() {
      if (current == null) remove()
    }
  }

  private companion object {
    const val TAG = "BlinkOverlay"
    const val CLOSE_TIMEOUT_MS = 1_500L
    val STRIP_WIDTHS = intArrayOf(450, 500, 570)
    const val STRIP_HEIGHT_DP = 80
    const val STRIP_HEIGHT_NARROW_DP = 144
    const val NARROW_DP = 400
    const val CARD_WIDTH_DP = 500
    const val CARD_HEIGHT_DP = 300
    const val LEGACY_STATUS_BAR_DP = 24
  }
}
