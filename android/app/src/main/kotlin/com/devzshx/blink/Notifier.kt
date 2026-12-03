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
    system.createNotificationChannels(
      listOf(
        NotificationChannel(STATUS, "Status", NotificationManager.IMPORTANCE_LOW).apply {
          setShowBadge(false)
          setSound(null, null)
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
        .setShowWhen(false)
        .setCategory(NotificationCompat.CATEGORY_STATUS)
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

  /** Re-posted on every change, so a dismissed notification returns (FR-BG-17). */
  fun postStatus(status: StatusMessage) = post(STATUS_ID, status(status))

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
  fun stoppedNotice() =
    post(
      STOPPED_ID,
      NotificationCompat.Builder(context, SERVICE)
        .setSmallIcon(R.drawable.ic_stat_blink)
        .setContentTitle("Blink stopped")
        .setContentText("Tap to resume breaks.")
        .setAutoCancel(true)
        .setContentIntent(openApp(REQUEST_RESUME))
        .build(),
    )

  fun cancelStoppedNotice() = manager.cancel(STOPPED_ID)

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
    const val STATUS = "status"
    const val BREAKS = "breaks"
    const val NATURAL = "natural_breaks"
    const val SERVICE = "service"

    const val STATUS_ID = 1
    const val BREAK_ID = 2
    const val IDLE_ID = 3
    const val STOPPED_ID = 4

    const val CONTROL_START_BREAK_NOW = "START_BREAK_NOW"
    const val CONTROL_ENABLE = "ENABLE"
    const val CONTROL_DISABLE = "DISABLE"

    private const val NOTICE_TIMEOUT_MS = 5_000L
    private const val REQUEST_OPEN = 0
    private const val REQUEST_SETTINGS = 1
    private const val REQUEST_RESUME = 2
  }
}
