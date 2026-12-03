package com.devzshx.blink

import android.content.ComponentName
import android.content.Context
import android.service.quicksettings.TileService
import android.util.Log

/**
 * One entry for tile, shortcut, receiver and notification actions: an
 * action reaches the engine directly while the service runs, otherwise
 * the service is started with the action (PRD Chapter 2, row 30).
 */
object Controls {
  private const val TAG = "BlinkControls"

  const val ACTION_PREFIX = "com.devzshx.blink.action."
  const val EXTRA_MINUTES = "minutes"

  /** Shortcut and receiver action names to engine control names. */
  fun fromIntentAction(action: String?): String? =
    when (action) {
      ACTION_PREFIX + "START_BREAK_NOW" -> Notifier.CONTROL_START_BREAK_NOW
      ACTION_PREFIX + "ENABLE" -> Notifier.CONTROL_ENABLE
      ACTION_PREFIX + "DISABLE" -> Notifier.CONTROL_DISABLE
      ACTION_PREFIX + "REST_OF_DAY" -> CONTROL_REST_OF_DAY
      else -> null
    }

  const val CONTROL_REST_OF_DAY = "REST_OF_DAY"

  /** Returns false when Android refused to start the service. */
  fun dispatch(context: Context, control: String, minutes: Int?): Boolean {
    val app = context.applicationContext as BlinkApplication
    if (BreakService.running) {
      app.hub.signal("onControlAction") { onControlAction(control, minutes?.toLong()) }
      return true
    }
    return try {
      context.startForegroundService(BreakService.controlIntent(context, control, minutes))
      true
    } catch (e: IllegalStateException) {
      // ForegroundServiceStartNotAllowedException (API 31) extends it.
      Log.w(TAG, "Could not start the service for $control: $e")
      false
    }
  }

  /** Asks the system to refresh the Quick Settings tile. */
  fun refreshTile(context: Context) =
    TileService.requestListeningState(context, ComponentName(context, BreaksTileService::class.java))
}
