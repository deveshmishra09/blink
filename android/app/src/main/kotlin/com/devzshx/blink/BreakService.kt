package com.devzshx.blink

import android.app.ActivityManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.Log
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import com.devzshx.blink.pigeon.DeviceState
import com.devzshx.blink.pigeon.OverlayCommand
import com.devzshx.blink.pigeon.OverlayKind
import com.devzshx.blink.pigeon.PlatformEffects
import com.devzshx.blink.pigeon.StatusMessage
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineGroup
import io.flutter.embedding.engine.dart.DartExecutor
import org.json.JSONObject

/**
 * The foreground service that keeps the engine isolate alive, as
 * BreakTimer's main process does (PRD FR-BG-1 to FR-BG-4).
 */
class BreakService : Service() {
  private val app
    get() = application as BlinkApplication

  private lateinit var notifier: Notifier
  private lateinit var state: ServiceState
  private lateinit var monitor: DeviceMonitor
  private lateinit var sounds: SoundPlayer
  private lateinit var media: MediaPauser
  private lateinit var overlay: OverlayController
  private lateinit var engine: FlutterEngine

  override fun onCreate() {
    super.onCreate()
    running = true
    notifier = Notifier(this).also { it.createChannels() }
    state = ServiceState(this)
    goForeground(null)
    state.wasRunning = true
    state.quit = false
    if (!refusedForeground) {
      state.stoppedNoticePosted = false
      notifier.cancelStoppedNotice()
    }
    Watchdog.schedule(this)

    sounds = SoundPlayer(this)
    media = MediaPauser(this)
    overlay =
      OverlayController(this, app) {
        app.hub.signal("onOverlayClosedExternally") { onOverlayClosedExternally() }
      }
    monitor = DeviceMonitor(this) { device -> app.hub.signal("onDeviceState") { onDeviceState(device) } }
    val loader = FlutterInjector.instance().flutterLoader()
    engine =
      app.engineGroup.createAndRunEngine(
        FlutterEngineGroup.Options(this)
          .setDartEntrypoint(
            DartExecutor.DartEntrypoint(
              loader.findAppBundlePath(),
              "package:blink/engine_main.dart",
              "engineMain",
            )
          )
      )
    val messenger = engine.dartExecutor.binaryMessenger
    PlatformEffects.setUp(messenger, Effects())
    app.hub.attachEngine(messenger)
    monitor.start()
    Log.i(TAG, "Service created")
    if (refusedForeground) stopRefused()
  }

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    // Every startForegroundService call must be answered with startForeground.
    goForeground(app.hub.lastStatus)
    if (refusedForeground) {
      stopRefused()
      return START_NOT_STICKY
    }
    val action = intent?.getStringExtra(EXTRA_CONTROL)
    if (action != null) {
      val minutes = if (intent.hasExtra(EXTRA_MINUTES)) intent.getIntExtra(EXTRA_MINUTES, 0).toLong() else null
      app.hub.signal("onControlAction") { onControlAction(action, minutes) }
    }
    return START_STICKY
  }

  override fun onDestroy() {
    Widgets.stopped(this)
    // Android stops a Restricted app's service soon after its screen closes: say so, once, unless the user quit.
    if (!state.quit && !refusedForeground && backgroundStartRefused() && !state.stoppedNoticePosted) {
      notifier.stoppedNotice(restricted = true)
      state.stoppedNoticePosted = true
    }
    monitor.stop()
    overlay.hide()
    media.release()
    app.hub.detachEngine()
    PlatformEffects.setUp(engine.dartExecutor.binaryMessenger, null)
    engine.destroy()
    sounds.release()
    running = false
    Log.i(TAG, "Service destroyed")
    super.onDestroy()
  }

  override fun onBind(intent: Intent?): IBinder? = null

  /**
   * Android refuses a foreground start, without an error, when the user has set Blink's battery use to Restricted
   * (Samsung's "deep sleeping") and no Blink screen is open: the service would run unseen and be stopped as idle a
   * minute later, so breaks would end without a word.
   */
  private var refusedForeground = false

  private fun goForeground(status: StatusMessage?) {
    refusedForeground = backgroundStartRefused()
    if (refusedForeground) {
      Log.w(TAG, "Foreground start refused: battery use is Restricted")
    }
    // A fresh start shows the status again, even if it was swiped away.
    ServiceState(this).statusDismissed = false
    ServiceCompat.startForeground(
      this,
      Notifier.STATUS_ID,
      notifier.status(status),
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
      } else {
        0
      },
    )
  }

  private fun backgroundStartRefused(): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
    val am = getSystemService(ActivityManager::class.java)
    if (!am.isBackgroundRestricted) return false
    val me = ActivityManager.RunningAppProcessInfo().also { ActivityManager.getMyMemoryState(it) }
    return me.importance != ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
  }

  /** Tells the user once, keeps wasRunning so a launch resumes, and stops without a restart. */
  private fun stopRefused() {
    if (!state.stoppedNoticePosted) {
      notifier.stoppedNotice(restricted = true)
      state.stoppedNoticePosted = true
    }
    stopSelf()
  }

  /** FR-BG-18: the engine has saved the quit; stop without restarting. */
  private fun quit() {
    state.quit = true
    state.wasRunning = false
    Watchdog.cancel(this)
    ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
    stopSelf()
  }

  private inner class Effects : PlatformEffects {
    override fun engineReady() {
      Log.i(TAG, "Engine ready")
      app.hub.engineReady()
    }

    override fun showOverlay(command: OverlayCommand) {
      if (command.kind == OverlayKind.BREAKING &&
        JSONObject(command.settingsJson).optBoolean("pauseMediaDuringBreaks")
      ) {
        media.hold()
      }
      if (overlay.show(command)) {
        app.fallbackCommand = null
        notifier.cancelFallbackNotice()
      } else {
        // FR-ENG-17: no permission; offer the break by notification.
        app.fallbackCommand = command
        Log.w(TAG, "Overlay unavailable, break offered by notification [${command.kind}]")
        if (!app.breakActivityOpen) {
          val session = JSONObject(command.sessionJson)
          notifier.fallbackNotice(
            JSONObject(command.settingsJson).getString("breakTitle"),
            showSnooze = session.getBoolean("showSnooze"),
            showSkip = session.getBoolean("showSkip"),
          )
        }
      }
      app.hub.broadcastOverlay(command)
    }

    override fun hideOverlay() {
      media.release()
      overlay.hide()
      endFallback()
      app.hub.broadcastOverlayHidden()
    }

    override fun closeOverlay() {
      media.release()
      overlay.close()
      endFallback()
      app.hub.broadcastOverlayClosing()
    }

    /** BreakActivity, if open, finishes after its exit animation. */
    private fun endFallback() {
      app.fallbackCommand = null
      notifier.cancelFallbackNotice()
    }

    override fun playSound(soundType: String, isStart: Boolean, volume: Double, silencedAllowed: Boolean) =
      sounds.play(soundType, isStart, volume, silencedAllowed)

    override fun showBreakNotification(title: String, body: String) = notifier.breakNotice(title, body)

    override fun showIdleNotification(body: String) = notifier.idleNotice(body)

    override fun updateStatus(status: StatusMessage) {
      notifier.postStatus(status)
      app.hub.broadcastStatus(status)
      Controls.refreshTile(this@BreakService)
      Widgets.publish(this@BreakService, status.widgetJson)
    }

    override fun setAutoLaunch(enabled: Boolean) {
      state.autoLaunch = enabled
    }

    override fun filesDir(): String = this@BreakService.filesDir.absolutePath

    override fun bootCount(): Long =
      Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT, 0).toLong()

    override fun deviceState(): DeviceState = monitor.current()

    override fun stopService() = quit()
  }

  companion object {
    private const val TAG = "BlinkService"
    private const val EXTRA_CONTROL = "control"
    private const val EXTRA_MINUTES = "minutes"

    @Volatile
    var running = false
      private set

    fun start(context: Context) =
      ContextCompat.startForegroundService(context, Intent(context, BreakService::class.java))

    fun controlIntent(context: Context, action: String, minutes: Int?): Intent =
      Intent(context, BreakService::class.java).putExtra(EXTRA_CONTROL, action).also {
        if (minutes != null) it.putExtra(EXTRA_MINUTES, minutes)
      }
  }
}
