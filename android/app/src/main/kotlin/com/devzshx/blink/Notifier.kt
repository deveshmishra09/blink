package com.devzshx.blink

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.devzshx.blink.pigeon.StatusMessage
import org.json.JSONObject

/** Channels and notifications of PRD Table 6.3 and FR-NOT-1 to FR-NOT-3. */
class Notifier(private val context: Context) {
  private val manager = NotificationManagerCompat.from(context)

  fun createChannels() {
    val system = context.getSystemService(NotificationManager::class.java)
    // A channel's importance is fixed once created: the quiet status
    // channel replaces the old one.
    system.deleteNotificationChannel(OLD_STATUS)
    system.createNotificationChannels(
      listOf(
        // Lowest importance: no sound, no status-bar icon, collapsed at
        // the foot of the shade.
        NotificationChannel(STATUS, "Status", NotificationManager.IMPORTANCE_MIN).apply {
          setShowBadge(false)
          setSound(null, null)
          enableVibration(false)
        },
        NotificationChannel(BREAKS, "Breaks", NotificationManager.IMPORTANCE_HIGH).apply {
          setSound(null, null)
        },
        NotificationChannel(NATURAL, "Detected breaks", NotificationManager.IMPORTANCE_DEFAULT)
          .apply { setSound(null, null) },
        NotificationChannel(SERVICE, "Service", NotificationManager.IMPORTANCE_DEFAULT),
      ),
    )
  }

  /** The ongoing status notification (FR-NOT-3); [status] is null at start. */
  fun status(status: StatusMessage?): Notification {
    val builder =
      NotificationCompat.Builder(context, STATUS)
        .setSmallIcon(R.drawable.ic_stat_blink)
        .setOngoing(true)
        .setOnlyAlertOnce(true)
        .setSilent(true)
        .setPriority(NotificationCompat.PRIORITY_MIN)
        .setShowWhen(false)
        .setCategory(NotificationCompat.CATEGORY_STATUS)
        .setDeleteIntent(dismissed())
        // The shade tints the icon's circle with this (the status bar keeps
        // it white, as Android requires): the mascot's pink.
        .setColor(BRAND_COLOR)
        .setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
        .setContentIntent(openApp(REQUEST_OPEN))
    if (status == null) {
      return builder.setContentTitle("Blink is starting").build()
    }
    builder.setContentTitle(status.headline)
    status.compactText?.let { builder.setSubText(it) }
    val lines = JSONObject(status.statusJson).getJSONArray("lines")
    val extra = (1 until lines.length()).map { lines.getString(it) }
    if (extra.isNotEmpty()) builder.setContentText(extra.joinToString("\n"))
    if (status.canStartBreakNow) {
      builder.addAction(0, "Start break now", control(CONTROL_START_BREAK_NOW, null))
    }
    if (status.breaksEnabled) {
      builder.addAction(0, "Disable 1 hour", control(CONTROL_DISABLE, 60))
    } else {
      builder.addAction(0, "Enable", control(CONTROL_ENABLE, null))
    }
    builder.addAction(0, "Settings", openApp(REQUEST_SETTINGS))
    return builder.build()
  }

  /**
   * Re-posted on every change. Android 14 and later let the user swipe it
   * away: then it stays away until the service next starts, instead of
   * returning a minute later.
   */
  fun postStatus(status: StatusMessage) {
    if (ServiceState(context).statusDismissed) return
    post(STATUS_ID, status(status))
  }

  private fun dismissed(): PendingIntent =
    PendingIntent.getBroadcast(
      context,
      REQUEST_DISMISSED,
      Intent(context, StatusDismissedReceiver::class.java),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

  /** FR-NOT-1: notification-mode break, auto-closing after 5 s. */
  fun breakNotice(title: String, body: String) =
    post(
      BREAK_ID,
      NotificationCompat.Builder(context, BREAKS)
        .setSmallIcon(R.drawable.ic_stat_blink)
        .setContentTitle(title)
        .setContentText(body)
        .setTimeoutAfter(NOTICE_TIMEOUT_MS)
        .setAutoCancel(true)
        .setContentIntent(openApp(REQUEST_OPEN))
        .build(),
    )

  /** FR-NOT-2: "Break automatically detected", auto-closing after 5 s. */
  fun idleNotice(body: String) =
    post(
      IDLE_ID,
      NotificationCompat.Builder(context, NATURAL)
        .setSmallIcon(R.drawable.ic_stat_blink)
        .setContentTitle("Break automatically detected")
        .setContentText(body)
        .setTimeoutAfter(NOTICE_TIMEOUT_MS)
        .setAutoCancel(true)
        .build(),
    )

  /** FR-BG-6: tapping starts the service from a foreground context. */
  fun stoppedNotice(restricted: Boolean = false) =
    post(
      STOPPED_ID,
      NotificationCompat.Builder(context, SERVICE)
        .setSmallIcon(R.drawable.ic_stat_blink)
        .setColor(BRAND_COLOR)
        .setContentTitle("Blink stopped")
        .setContentText(
          if (restricted) {
            "Battery use is Restricted for Blink. Tap to resume, then allow it."
          } else {
            "Tap to resume breaks."
          }
        )
        .setAutoCancel(true)
        .setContentIntent(openApp(REQUEST_RESUME))
        .build(),
    )

  fun cancelStoppedNotice() = manager.cancel(STOPPED_ID)

  /**
   * FR-ENG-17: heads-up notice when the overlay cannot be shown. Start
   * opens BreakActivity; Snooze and Skip act like the strip buttons.
   */
  fun fallbackNotice(title: String, showSnooze: Boolean, showSkip: Boolean) {
    val start =
      PendingIntent.getActivity(
        context,
        REQUEST_BREAK,
        Intent(context, BreakActivity::class.java)
          .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
          .putExtra(BreakActivity.EXTRA_START, true),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
      )
    val builder =
      NotificationCompat.Builder(context, BREAKS)
        .setSmallIcon(R.drawable.ic_stat_blink)
        .setContentTitle(title)
        .setContentText("Allow Blink to appear over other apps to see breaks over your apps.")
        .setPriority(NotificationCompat.PRIORITY_HIGH)
        .setCategory(NotificationCompat.CATEGORY_REMINDER)
        .setOngoing(true)
        .setContentIntent(start)
        .addAction(0, "Start", start)
    if (showSnooze) builder.addAction(0, "Snooze", control(CONTROL_SNOOZE, null))
    if (showSkip) builder.addAction(0, "Skip", control(CONTROL_SKIP, null))
    post(FALLBACK_ID, builder.build())
  }

  fun cancelFallbackNotice() = manager.cancel(FALLBACK_ID)

  private fun post(id: Int, notification: Notification) {
    if (
      Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
        ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) !=
          PackageManager.PERMISSION_GRANTED
    ) {
      return
    }
    manager.notify(id, notification)
  }

  private fun openApp(request: Int): PendingIntent =
    PendingIntent.getActivity(
      context,
      request,
      Intent(context, MainActivity::class.java)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        .putExtra(MainActivity.EXTRA_ROUTE, if (request == REQUEST_SETTINGS) "settings" else "home"),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

  private fun control(action: String, minutes: Int?): PendingIntent =
    PendingIntent.getForegroundService(
      context,
      action.hashCode(),
      BreakService.controlIntent(context, action, minutes),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

  companion object {
    const val STATUS = "status_quiet"
    private const val OLD_STATUS = "status"
    const val BREAKS = "breaks"
    const val NATURAL = "natural_breaks"
    const val SERVICE = "service"

    /** The mascot's magenta-pink, sampled from its art. */
    private const val BRAND_COLOR = 0xFFE36FE8.toInt()

    const val STATUS_ID = 1
    const val BREAK_ID = 2
    const val IDLE_ID = 3
    const val STOPPED_ID = 4
    const val FALLBACK_ID = 5

    const val CONTROL_START_BREAK_NOW = "START_BREAK_NOW"
    const val CONTROL_START = "START"
    const val CONTROL_ENABLE = "ENABLE"
    const val CONTROL_DISABLE = "DISABLE"
    const val CONTROL_SNOOZE = "SNOOZE"
    const val CONTROL_SKIP = "SKIP"

    private const val NOTICE_TIMEOUT_MS = 5_000L
    private const val REQUEST_OPEN = 0
    private const val REQUEST_SETTINGS = 1
    private const val REQUEST_RESUME = 2
    private const val REQUEST_BREAK = 3
    private const val REQUEST_DISMISSED = 4
  }
}
