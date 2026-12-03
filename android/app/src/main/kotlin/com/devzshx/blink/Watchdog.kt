package com.devzshx.blink

import android.app.ActivityManager
import android.app.ApplicationExitInfo
import android.content.Context
import android.os.Build
import android.util.Log
import androidx.work.CoroutineWorker
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.WorkerParameters
import java.util.concurrent.TimeUnit

/**
 * Restarts a service the system killed (PRD FR-BG-6, FR-BG-19, FR-BG-21).
 * Runs every 15 minutes; never retries in a loop.
 */
class Watchdog(context: Context, params: WorkerParameters) : CoroutineWorker(context, params) {
  override suspend fun doWork(): Result {
    val state = ServiceState(applicationContext)
    if (BreakService.running || state.quit || !state.wasRunning) return Result.success()
    if (stoppedByUser()) {
      Log.i(TAG, "Stopped from Task Manager, treated as Quit")
      state.quit = true
      state.wasRunning = false
      cancel(applicationContext)
      return Result.success()
    }
    startOrNotify(applicationContext, state, "watchdog")
    return Result.success()
  }

  /** Android 14 Task Manager "Stop" is reported as a user request. */
  private fun stoppedByUser(): Boolean {
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return false
    val am = applicationContext.getSystemService(ActivityManager::class.java)
    val last = am.getHistoricalProcessExitReasons(applicationContext.packageName, 0, 1).firstOrNull()
    return last?.reason == ApplicationExitInfo.REASON_USER_REQUESTED
  }

  companion object {
    private const val TAG = "BlinkWatchdog"
    private const val NAME = "blink-watchdog"

    fun schedule(context: Context) {
      WorkManager.getInstance(context)
        .enqueueUniquePeriodicWork(
          NAME,
          ExistingPeriodicWorkPolicy.KEEP,
          PeriodicWorkRequestBuilder<Watchdog>(15, TimeUnit.MINUTES).build(),
        )
    }

    fun cancel(context: Context) {
      WorkManager.getInstance(context).cancelUniqueWork(NAME)
    }

    /**
     * Starts the service from the background, or posts the "Blink stopped"
     * notice once when Android refuses (FR-BG-6).
     */
    fun startOrNotify(context: Context, state: ServiceState, source: String) {
      try {
        BreakService.start(context)
        Log.i(TAG, "Service started by $source")
      } catch (e: IllegalStateException) {
        // ForegroundServiceStartNotAllowedException (API 31) extends it.
        Log.w(TAG, "Service start from $source refused: $e")
        if (!state.stoppedNoticePosted) {
          Notifier(context).apply {
            createChannels()
            stoppedNotice()
          }
          state.stoppedNoticePosted = true
        }
      }
    }
  }
}
