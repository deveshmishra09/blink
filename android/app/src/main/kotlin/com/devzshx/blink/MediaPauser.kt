package com.devzshx.blink

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.util.Log

/**
 * "Pause media during breaks": while a break runs, Blink holds transient
 * audio focus, so music, video and podcast apps that follow Android's
 * audio focus rules pause, and resume when the focus is given back at the
 * end of the break. Apps that ignore audio focus keep playing.
 */
class MediaPauser(context: Context) {
  private val audio = context.getSystemService(AudioManager::class.java)
  private val request =
    AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
      .setAudioAttributes(
        AudioAttributes.Builder()
          .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
          .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
          .build()
      )
      .setOnAudioFocusChangeListener {}
      .build()
  private var holding = false

  /** Takes focus once per break; never during a call. */
  fun hold() {
    if (holding) return
    if (audio.mode in CALL_MODES) {
      Log.i(TAG, "Media not paused [call in progress]")
      return
    }
    holding = audio.requestAudioFocus(request) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    Log.i(TAG, if (holding) "Media paused for the break" else "Audio focus refused")
  }

  fun release() {
    if (!holding) return
    audio.abandonAudioFocusRequest(request)
    holding = false
    Log.i(TAG, "Media focus returned")
  }

  private companion object {
    const val TAG = "BlinkMedia"
    val CALL_MODES =
      setOf(AudioManager.MODE_IN_CALL, AudioManager.MODE_IN_COMMUNICATION, AudioManager.MODE_RINGTONE)
  }
}
