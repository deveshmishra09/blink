package com.devzshx.blink

import android.content.Context
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Settings, onboarding and Home (PRD Table 3.1). Opening it starts breaks. */
class MainActivity : FlutterActivity() {
  private val app
    get() = application as BlinkApplication

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // A launch ends a Quit (FR-BG-18).
    ServiceState(this).quit = false
    if (!BreakService.running) BreakService.start(this)
  }

  override fun provideFlutterEngine(context: Context): FlutterEngine =
    app.engineGroup.createAndRunDefaultEngine(context)

  override fun shouldDestroyEngineWithHost(): Boolean = true

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    app.hub.attachUi(flutterEngine.dartExecutor.binaryMessenger)
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    app.hub.detachUi(flutterEngine.dartExecutor.binaryMessenger)
    super.cleanUpFlutterEngine(flutterEngine)
  }

  companion object {
    const val EXTRA_ROUTE = "route"
  }
}
