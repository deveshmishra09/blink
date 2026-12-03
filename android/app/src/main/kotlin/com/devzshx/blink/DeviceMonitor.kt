package com.devzshx.blink

import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import androidx.core.content.ContextCompat
import com.devzshx.blink.pigeon.DeviceState

/**
 * Screen, keyguard and call state for the engine (PRD FR-BG-8, FR-BG-10,
 * FR-ENG-22). Reports on every screen or time broadcast (the engine ticks
 * on each), and polls keyguard and call state every 2 s while the screen is
 * on: the keyguard listener needs a privileged permission, and one poll
 * covers both on every API level.
 */
class DeviceMonitor(private val context: Context, private val onChange: (DeviceState) -> Unit) {
  private val power = context.getSystemService(PowerManager::class.java)
  private val keyguard = context.getSystemService(KeyguardManager::class.java)
  private val audio = context.getSystemService(AudioManager::class.java)
  private val handler = Handler(Looper.getMainLooper())
  private var last: DeviceState? = null
  private var started = false

  private val receiver =
    object : BroadcastReceiver() {
      override fun onReceive(context: Context, intent: Intent) = report(force = true)
    }


  private val poll =
    object : Runnable {
      override fun run() {
        if (!started) return
        if (power.isInteractive) report(force = false)
        handler.postDelayed(this, POLL_MS)
      }
    }

  fun current(): DeviceState =
    DeviceState(
      interactive = power.isInteractive,
      locked = keyguard.isKeyguardLocked,
      inCall = audio.mode in CALL_MODES,
    )

  fun start() {
    if (started) return
    started = true
    val filter =
      IntentFilter().apply {
        addAction(Intent.ACTION_SCREEN_ON)
        addAction(Intent.ACTION_SCREEN_OFF)
        addAction(Intent.ACTION_USER_PRESENT)
        addAction(Intent.ACTION_TIME_CHANGED)
        addAction(Intent.ACTION_TIMEZONE_CHANGED)
      }
    ContextCompat.registerReceiver(context, receiver, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    handler.postDelayed(poll, POLL_MS)
  }

  fun stop() {
    if (!started) return
    started = false
    context.unregisterReceiver(receiver)
    handler.removeCallbacks(poll)
  }

  private fun report(force: Boolean) {
    val state = current()
    if (!force && state == last) return
    last = state
    onChange(state)
  }

  private companion object {
    const val POLL_MS = 2_000L
    val CALL_MODES =
      setOf(AudioManager.MODE_IN_CALL, AudioManager.MODE_IN_COMMUNICATION, AudioManager.MODE_RINGTONE)
  }
}
