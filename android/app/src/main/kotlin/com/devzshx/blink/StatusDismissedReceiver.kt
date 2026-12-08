package com.devzshx.blink

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * The status notification's delete intent: the user swiped it away
 * (allowed from Android 14). Blink stops re-posting it until the service
 * next starts; the service keeps running.
 */
class StatusDismissedReceiver : BroadcastReceiver() {
  override fun onReceive(context: Context, intent: Intent) {
    ServiceState(context).statusDismissed = true
  }
}
