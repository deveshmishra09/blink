package com.devzshx.blink

import android.content.Context
import androidx.core.content.edit

/**
 * What the receivers and the watchdog need to know without starting the
 * engine: whether to start at boot, whether the service should be running,
 * and whether the user quit (PRD FR-BG-5, FR-BG-18, FR-BG-19).
 */
class ServiceState(context: Context) {
  private val prefs = context.getSharedPreferences("service_state", Context.MODE_PRIVATE)

  /** Mirrors `Settings.autoLaunch`, set by the engine's SetAutoLaunch effect. */
  var autoLaunch: Boolean
    get() = prefs.getBoolean(KEY_AUTO_LAUNCH, true)
    set(value) = prefs.edit { putBoolean(KEY_AUTO_LAUNCH, value) }

  /** The user quit; nothing restarts the service until launch or boot. */
  var quit: Boolean
    get() = prefs.getBoolean(KEY_QUIT, false)
    set(value) = prefs.edit { putBoolean(KEY_QUIT, value) }

  /** The service was started and not quit (restart after an app update). */
  var wasRunning: Boolean
    get() = prefs.getBoolean(KEY_WAS_RUNNING, false)
    set(value) = prefs.edit { putBoolean(KEY_WAS_RUNNING, value) }

  /** The "Blink stopped" notice was posted; reset when the service starts. */
  var stoppedNoticePosted: Boolean
    get() = prefs.getBoolean(KEY_STOPPED_NOTICE, false)
    set(value) = prefs.edit { putBoolean(KEY_STOPPED_NOTICE, value) }

  /** The user swiped the status notification away (Android 14+). */
  var statusDismissed: Boolean
    get() = prefs.getBoolean(KEY_STATUS_DISMISSED, false)
    set(value) = prefs.edit { putBoolean(KEY_STATUS_DISMISSED, value) }

  private companion object {
    const val KEY_AUTO_LAUNCH = "autoLaunch"
    const val KEY_QUIT = "quit"
    const val KEY_WAS_RUNNING = "wasRunning"
    const val KEY_STOPPED_NOTICE = "stoppedNoticePosted"
    const val KEY_STATUS_DISMISSED = "statusDismissed"
  }
}
