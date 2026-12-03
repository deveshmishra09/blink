package com.devzshx.blink

import android.content.Context
import android.os.Bundle
import com.devzshx.blink.pigeon.OverlayCommand
import com.devzshx.blink.pigeon.OverlayHost
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineGroup
import io.flutter.embedding.engine.dart.DartExecutor

/**
 * Full-screen break when the overlay cannot be shown (PRD FR-ENG-17),
 * rendered by the overlay engine. Not shown over the lock screen.
 */
class BreakActivity : FlutterActivity() {
  private val app
    get() = application as BlinkApplication

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    app.breakActivityOpen = true
    if (savedInstanceState == null && intent.getBooleanExtra(EXTRA_START, false)) {
      app.hub.signal("onControlAction") { onControlAction(Notifier.CONTROL_START, null) }
    }
  }

  override fun onDestroy() {
    app.breakActivityOpen = false
    super.onDestroy()
  }

  override fun provideFlutterEngine(context: Context): FlutterEngine =
    app.engineGroup.createAndRunEngine(
      FlutterEngineGroup.Options(context)
        .setDartEntrypoint(
          DartExecutor.DartEntrypoint(
            FlutterInjector.instance().flutterLoader().findAppBundlePath(),
            "package:blink/overlay_main.dart",
            "overlayMain",
          )
        )
    )

  override fun shouldDestroyEngineWithHost(): Boolean = true

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    app.hub.attachUi(messenger)
    OverlayHost.setUp(messenger, Host())
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    OverlayHost.setUp(messenger, null)
    app.hub.detachUi(messenger)
    super.cleanUpFlutterEngine(flutterEngine)
  }

  private inner class Host : OverlayHost {
    override fun current(): OverlayCommand? = app.fallbackCommand

    override fun closed() = finish()
  }

  companion object {
    const val EXTRA_START = "start"
  }
}
