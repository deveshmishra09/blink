package com.devzshx.blink

import android.app.Application
import com.devzshx.blink.pigeon.OverlayCommand
import io.flutter.embedding.engine.FlutterEngineGroup
import kotlinx.coroutines.MainScope

/** Owns the engine group and the hub for the whole process (PRD Table 3.1). */
class BlinkApplication : Application() {
  lateinit var engineGroup: FlutterEngineGroup
    private set

  lateinit var hub: EngineHub
    private set

  /**
   * The break the overlay could not show (no permission), rendered by
   * BreakActivity instead (PRD FR-ENG-17); null when none.
   */
  var fallbackCommand: OverlayCommand? = null

  /** Whether BreakActivity is open. */
  var breakActivityOpen = false

  override fun onCreate() {
    super.onCreate()
    engineGroup = FlutterEngineGroup(this)
    hub = EngineHub(this, MainScope())
  }

  /** Light or dark changed: widgets following the phone redraw in the new colours. */
  override fun onConfigurationChanged(newConfig: android.content.res.Configuration) {
    super.onConfigurationChanged(newConfig)
    Widgets.updateAll(this)
  }
}
