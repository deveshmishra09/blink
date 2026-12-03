package com.devzshx.blink

import android.app.Activity
import android.os.Bundle

/**
 * Invisible target of the app shortcuts (PRD FR-UI-12): launched from the
 * foreground, so it may start the service, then it finishes at once.
 */
class ControlActivity : Activity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    val control = Controls.fromIntentAction(intent.action)
    if (control != null) {
      val minutes =
        if (intent.hasExtra(Controls.EXTRA_MINUTES)) intent.getIntExtra(Controls.EXTRA_MINUTES, 0) else null
      Controls.dispatch(this, control, minutes)
    }
    finish()
  }
}
