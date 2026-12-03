package com.devzshx.blink

import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.util.Log
import io.flutter.FlutterInjector

/**
 * Plays BreakTimer's WAV files (PRD FR-SND-1, FR-SND-2). Two pools: the
 * normal one follows the notification volume; the alarm one sounds in
 * silent, vibrate and alarm-allowing Do Not Disturb modes when the user
 * has turned "Play sounds in silent and Do Not Disturb modes" on.
 */
class SoundPlayer(private val context: Context) {
  private val audio = context.getSystemService(AudioManager::class.java)
  private val notifications = context.getSystemService(NotificationManager::class.java)
  private val normal = pool(AudioAttributes.USAGE_NOTIFICATION_EVENT)
  private val alarm = pool(AudioAttributes.USAGE_ALARM)
  private val normalIds = load(normal)
  private val alarmIds = load(alarm)

  fun play(soundType: String, isStart: Boolean, volume: Double, silencedAllowed: Boolean) {
    val key = "${soundType.lowercase()}_${if (isStart) "start" else "end"}"
    val reason = skipReason(silencedAllowed)
    if (reason != null) {
      Log.i(TAG, "Sound $key skipped [$reason]")
      return
    }
    val useAlarm = silencedAllowed && !normalModeAllowsSound()
    val ids = if (useAlarm) alarmIds else normalIds
    val id = ids[key]
    if (id == null) {
      Log.w(TAG, "Unknown sound $key")
      return
    }
    val v = volume.toFloat().coerceIn(0f, 1f)
    (if (useAlarm) alarm else normal).play(id, v, v, 1, 0, 1f)
  }

  fun release() {
    normal.release()
    alarm.release()
  }

  private fun skipReason(silencedAllowed: Boolean): String? {
    if (audio.mode in CALL_MODES) return "call in progress"
    val filter = notifications.currentInterruptionFilter
    if (silencedAllowed) {
      return if (filter == NotificationManager.INTERRUPTION_FILTER_NONE) "total silence" else null
    }
    if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return "ringer silent or vibrate"
    if (filter != NotificationManager.INTERRUPTION_FILTER_ALL) return "do not disturb"
    return null
  }

  private fun normalModeAllowsSound(): Boolean =
    audio.ringerMode == AudioManager.RINGER_MODE_NORMAL &&
      notifications.currentInterruptionFilter == NotificationManager.INTERRUPTION_FILTER_ALL

  private fun pool(usage: Int): SoundPool =
    SoundPool.Builder()
      .setMaxStreams(2)
      .setAudioAttributes(
        AudioAttributes.Builder()
          .setUsage(usage)
          .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
          .build()
      )
      .build()

  private fun load(pool: SoundPool): Map<String, Int> {
    val loader = FlutterInjector.instance().flutterLoader()
    return buildMap {
      for (type in TYPES) {
        for (cue in listOf("start", "end")) {
          val key = "${type}_$cue"
          context.assets.openFd(loader.getLookupKeyForAsset("assets/sounds/$key.wav")).use {
            put(key, pool.load(it, 1))
          }
        }
      }
    }
  }

  private companion object {
    const val TAG = "BlinkSound"
    val TYPES = listOf("gong", "blip", "bloop", "ping", "scifi")
    val CALL_MODES =
      setOf(AudioManager.MODE_IN_CALL, AudioManager.MODE_IN_COMMUNICATION, AudioManager.MODE_RINGTONE)
  }
}
