package com.devzshx.blink

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Starts the service at boot when "Start at login" is on, and after an
 * app update when it was running (PRD Table 4.1, FR-BG-5).
 */
class BootReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    val state = ServiceState(context)
    when (intent.action) {
      Intent.ACTION_BOOT_COMPLETED -> {
        // A reboot ends a Quit, as a desktop login would.
        state.quit = false
        if (state.autoLaunch) Watchdog.startOrNotify(context, state, "boot")
      }
      Intent.ACTION_MY_PACKAGE_REPLACED -> {
        if (state.wasRunning && !state.quit) Watchdog.startOrNotify(context, state, "update")
      }
    }
  }
}
