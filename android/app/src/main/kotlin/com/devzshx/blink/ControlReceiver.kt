package com.devzshx.blink

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Scripted ENABLE and DISABLE (optional `minutes` extra), protected by the
 * signature permission com.devzshx.blink.permission.CONTROL (PRD Table 7.2).
 */
class ControlReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    val control = Controls.fromIntentAction(intent.action) ?: return
    if (control != Notifier.CONTROL_ENABLE && control != Notifier.CONTROL_DISABLE) return
    val minutes =
      if (intent.hasExtra(Controls.EXTRA_MINUTES)) intent.getIntExtra(Controls.EXTRA_MINUTES, 0) else null
    Controls.dispatch(context, control, minutes)
  }
}
