package com.example.blink

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.media.MediaPlayer
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "blink/foreground"
    private var bannerView: View? = null
    private var popupView: View? = null
    private var popupHandler: Handler? = null
    private var popupRunnable: Runnable? = null
    private lateinit var windowManager: WindowManager
    private var deviceUnlockedReceiver: BroadcastReceiver? = null
    private var mediaPlayer: MediaPlayer? = null
    private val preferenceName = "BlinkPreferences"
    private val startAtLoginKey = "startAtLogin"

    private fun preferences() =
        getSharedPreferences(preferenceName, Context.MODE_PRIVATE)

    private fun isDeviceUnlocked(): Boolean {
        val keyguardManager =
            getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        return !keyguardManager.isKeyguardLocked
    }

    private fun notifyUnlockState() {
        flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
            MethodChannel(messenger, channelName).invokeMethod(
                "deviceUnlockState",
                isDeviceUnlocked(),
            )
        }
    }

    override fun onStart() {
        super.onStart()
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_USER_PRESENT)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        deviceUnlockedReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                notifyUnlockState()
            }
        }
        registerReceiver(deviceUnlockedReceiver, filter)
        notifyUnlockState()
    }

    override fun onStop() {
        deviceUnlockedReceiver?.let { unregisterReceiver(it) }
        deviceUnlockedReceiver = null
        super.onStop()
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    private fun playSound(args: Map<*, *>) {
        val soundName = args["sound"] as? String
        if (soundName == null || soundName == "None") {
            return
        }
        val fileName = when (soundName) {
            "Gong" -> "gong.wav"
            "Chime" -> "chime.wav"
            "Bell" -> "bell.wav"
            "Soft Ping" -> "softPing.wav"
            else -> return
        }
        val volume = ((args["volume"] as? Number)?.toFloat() ?: 100f)
            .coerceIn(0f, 100f) / 100f

        mediaPlayer?.release()
        mediaPlayer = MediaPlayer()
        try {
            assets.openFd("flutter_assets/assets/audio/$fileName").use { descriptor ->
                mediaPlayer?.apply {
                    setDataSource(
                        descriptor.fileDescriptor,
                        descriptor.startOffset,
                        descriptor.length,
                    )
                    setVolume(volume, volume)
                    setOnCompletionListener {
                        it.release()
                        if (mediaPlayer === it) {
                            mediaPlayer = null
                        }
                    }
                    prepare()
                    start()
                }
            }
        } catch (_: Exception) {
            mediaPlayer?.release()
            mediaPlayer = null
        }
    }

    private fun roundedBackground(color: Int, radiusDp: Int, strokeColor: Int? = null): GradientDrawable =
        GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(radiusDp).toFloat()
            setColor(color)
            strokeColor?.let { setStroke(dp(1), it) }
        }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    private fun overlayParams(): WindowManager.LayoutParams {
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
        return WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            type,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            android.graphics.PixelFormat.TRANSLUCENT,
        )
    }

    private fun hideBanner() {
        bannerView?.let {
            if (it.isAttachedToWindow) windowManager.removeView(it)
        }
        bannerView = null
    }

    private fun hidePopup() {
        popupRunnable?.let { popupHandler?.removeCallbacks(it) }
        popupRunnable = null
        popupHandler = null
        popupView?.let {
            if (it.isAttachedToWindow) windowManager.removeView(it)
        }
        popupView = null
    }

    private fun actionButton(text: String, color: Int): Button {
        return Button(this).apply {
            this.text = text
            setTextColor(color)
            textSize = 12f
            setPadding(dp(14), dp(8), dp(14), dp(8))
            background = roundedBackground(
                Color.TRANSPARENT,
                8,
                Color.argb(138, Color.red(color), Color.green(color), Color.blue(color)),
            )
            minHeight = dp(40)
        }
    }

    private fun showBanner(args: Map<*, *>) {
        hideBanner()
        val title = args["title"] as? String ?: "Start your break when ready..."
        val primary = (args["primary"] as? Number)?.toInt() ?: Color.parseColor("#14649C")
        val text = (args["text"] as? Number)?.toInt() ?: Color.WHITE
        val showSnooze = args["showSnooze"] as? Boolean ?: true
        val showSkip = args["showSkip"] as? Boolean ?: false

        val container = LinearLayout(this).apply {
            orientation = if (showSkip) LinearLayout.VERTICAL else LinearLayout.HORIZONTAL
            setPadding(dp(20), dp(16), dp(20), dp(16))
            background = roundedBackground(primary, 12)
            elevation = dp(10).toFloat()
        }
        val titleView = TextView(this).apply {
            this.text = title
            setTextColor(text)
            textSize = 16f
            typeface = Typeface.DEFAULT_BOLD
        }
        container.addView(titleView)

        val buttons = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
        }
        fun addButton(label: String, action: String) {
            val button = actionButton(label, text)
            button.setOnClickListener {
                hideBanner()
                flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                    MethodChannel(messenger, channelName)
                        .invokeMethod("overlayAction", action)
                }
            }
            if (buttons.childCount > 0) {
                button.layoutParams = LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT,
                ).apply {
                    leftMargin = dp(12)
                }
            }
            buttons.addView(button)
        }
        addButton("Start", "start")
        if (showSnooze) addButton("Snooze", "snooze")
        if (showSkip) addButton("Skip", "skip")

        if (showSkip) {
            container.addView(
                TextView(this).apply { minimumHeight = 16 },
            )
            container.addView(buttons)
        } else {
            titleView.layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f,
            )
            buttons.layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            )
            container.addView(buttons)
        }

        val params = overlayParams().apply {
            gravity = Gravity.TOP
            width = resources.displayMetrics.widthPixels - dp(32)
            height = WindowManager.LayoutParams.WRAP_CONTENT
            y = dp(30)
        }
        bannerView = container
        windowManager.addView(container, params)
    }

    private fun showPopup(args: Map<*, *>) {
        hidePopup()
        val title = args["title"] as? String ?: "Time for a break."
        val message = args["message"] as? String ?: ""
        val primary = (args["primary"] as? Number)?.toInt() ?: Color.parseColor("#14649C")
        val text = (args["text"] as? Number)?.toInt() ?: Color.WHITE
        val backdrop = ((args["backdrop"] as? Double)?.toFloat() ?: 75f)
            .coerceIn(20f, 100f) / 100f
        val allowCancel = args["allowCancel"] as? Boolean ?: true
        var remaining = (args["seconds"] as? Int) ?: 1

        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.argb((backdrop * 255).toInt(), 0, 0, 0))
        }
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(28), dp(28), dp(28), dp(28))
            background = roundedBackground(primary, 12)
            elevation = dp(24).toFloat()
        }
        val titleRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        val titleView = TextView(this).apply {
            this.text = title
            setTextColor(text)
            textSize = 24f
            typeface = Typeface.DEFAULT_BOLD
            layoutParams = LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
        }
        titleRow.addView(titleView)
        if (allowCancel) {
            val cancel = actionButton("Cancel Break", text)
            cancel.setOnClickListener {
                hidePopup()
                flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                    MethodChannel(messenger, channelName)
                        .invokeMethod("overlayAction", "cancel")
                }
            }
            titleRow.addView(cancel)
        }
        val messageView = TextView(this).apply {
            this.text = message
            setTextColor(text)
            textSize = 16f
            setPadding(0, dp(16), 0, dp(20))
        }
        val countdown = TextView(this).apply {
            setTextColor(text)
            textSize = 18f
            gravity = Gravity.END
        }
        card.addView(titleRow)
        card.addView(messageView)
        card.addView(countdown)
        val screenWidth = resources.displayMetrics.widthPixels
        val cardWidth = minOf(dp(440), screenWidth - dp(48))
        val cardParams = FrameLayout.LayoutParams(
            cardWidth,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER,
        )
        root.addView(card, cardParams)

        popupView = root
        val params = overlayParams().apply {
            gravity = Gravity.CENTER
            height = WindowManager.LayoutParams.MATCH_PARENT
            width = WindowManager.LayoutParams.MATCH_PARENT
            flags = WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN
        }
        windowManager.addView(root, params)
        popupHandler = Handler(Looper.getMainLooper())
        popupRunnable = object : Runnable {
            override fun run() {
                val minutes = remaining / 60
                val seconds = remaining % 60
                countdown.text =
                    String.format("%02d:%02d", minutes, seconds)
                if (remaining <= 1) {
                    hidePopup()
                    flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
                        MethodChannel(messenger, channelName)
                            .invokeMethod("overlayAction", "completed")
                    }
                } else {
                    remaining--
                    popupHandler?.postDelayed(this, 1000)
                }
            }
        }
        popupHandler?.post(popupRunnable!!)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "canDrawOverlays" -> {
                    result.success(
                        Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                            Settings.canDrawOverlays(this),
                    )
                }
                "openOverlaySettings" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        )
                        startActivity(intent)
                    }
                    result.success(null)
                }
                "bringAppToFront" -> {
                    result.success(null)
                }
                "moveAppToBackground" -> {
                    result.success(null)
                }
                "setStartAtLogin" -> {
                    val enabled = call.arguments as? Boolean ?: true
                    preferences().edit()
                        .putBoolean(startAtLoginKey, enabled)
                        .apply()
                    result.success(null)
                }
                "getStartAtLogin" -> {
                    result.success(
                        preferences().getBoolean(startAtLoginKey, true),
                    )
                }
                "isDeviceUnlocked" -> {
                    result.success(isDeviceUnlocked())
                }
                "showBanner" -> {
                    val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                    showBanner(args)
                    result.success(null)
                }
                "hideBanner" -> {
                    hideBanner()
                    result.success(null)
                }
                "showPopup" -> {
                    val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                    showPopup(args)
                    result.success(null)
                }
                "hidePopup" -> {
                    hidePopup()
                    result.success(null)
                }
                "playSound" -> {
                    val args = call.arguments as? Map<*, *> ?: emptyMap<Any, Any>()
                    playSound(args)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

}
