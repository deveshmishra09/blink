package com.devzshx.blink

import android.app.NotificationManager
import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.util.Log
import io.flutter.FlutterInjector
import java.io.IOException

/**
 * Plays the break sounds (PRD FR-SND-1, FR-SND-2). Notification usage
 * follows the notification volume; alarm usage sounds in silent, vibrate
 * and alarm-allowing Do Not Disturb modes when the user has turned "Play
 * sounds in silent and Do Not Disturb modes" on.
 *
 * MediaPlayer rather than SoundPool: SoundPool cuts sounds whose decoded
 * PCM passes about 1 MB, and some of the sounds run several seconds. One
 * sound plays at a time; a new one, or "none", stops the last.
 */
class SoundPlayer(private val context: Context) {
  private val audio = context.getSystemService(AudioManager::class.java)
  private val notifications = context.getSystemService(NotificationManager::class.java)
  private var current: MediaPlayer? = null

  fun play(soundType: String, isStart: Boolean, volume: Double, silencedAllowed: Boolean) {
    val stem = soundType.lowercase()
    // A new sound, or "none", ends the one playing (the Look preview's
    // pause plays "none").
    stop()
    if (stem == "none") return
    val reason = skipReason(silencedAllowed)
    if (reason != null) {
      Log.i(TAG, "Sound $stem skipped [$reason]")
      return
    }
    val asset = assetFor(stem, isStart)
    if (asset == null) {
      Log.w(TAG, "Unknown sound $stem")
      return
    }
    val useAlarm = silencedAllowed && !normalModeAllowsSound()
    val v = volume.toFloat().coerceIn(0f, 1f)
    val player = MediaPlayer()
    try {
      player.setAudioAttributes(
        AudioAttributes.Builder()
          .setUsage(if (useAlarm) AudioAttributes.USAGE_ALARM else AudioAttributes.USAGE_NOTIFICATION_EVENT)
          .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
          .build()
      )
      context.assets.openFd(asset).use { player.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
      player.setVolume(v, v)
      player.setOnCompletionListener { done(it) }
      player.setOnErrorListener { mp, what, extra ->
        Log.w(TAG, "Sound $stem failed [$what/$extra]")
        done(mp)
        true
      }
      player.prepare()
      player.start()
      current = player
    } catch (e: IOException) {
      Log.w(TAG, "Sound $stem failed", e)
      player.release()
    } catch (e: IllegalStateException) {
      Log.w(TAG, "Sound $stem failed", e)
      player.release()
    }
  }

  fun release() = stop()

  private fun stop() {
    current?.let {
      runCatching { it.stop() }
      it.release()
    }
    current = null
  }

  private fun done(player: MediaPlayer) {
    if (current === player) current = null
    player.release()
  }

  /** `<stem>_<cue>.ogg` when the sound has two cues, else `<stem>.ogg`. */
  private fun assetFor(stem: String, isStart: Boolean): String? {
    val loader = FlutterInjector.instance().flutterLoader()
    val cue = if (isStart) "start" else "end"
    for (name in listOf("${stem}_$cue.ogg", "$stem.ogg")) {
      val key = loader.getLookupKeyForAsset("assets/sounds/$name")
      if (exists(key)) return key
    }
    return null
  }

  private fun exists(key: String): Boolean =
    try {
      context.assets.openFd(key).close()
      true
    } catch (e: IOException) {
      false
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

  private companion object {
    const val TAG = "BlinkSound"
    val CALL_MODES =
      setOf(AudioManager.MODE_IN_CALL, AudioManager.MODE_IN_COMMUNICATION, AudioManager.MODE_RINGTONE)
  }
}
