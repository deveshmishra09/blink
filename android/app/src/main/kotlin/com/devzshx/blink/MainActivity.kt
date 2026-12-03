package com.devzshx.blink

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.net.toUri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.ContextCompat
import androidx.core.content.pm.PackageInfoCompat
import com.devzshx.blink.pigeon.AppInfo
import com.devzshx.blink.pigeon.PermissionState
import com.devzshx.blink.pigeon.SystemApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/** Settings, onboarding and Home (PRD Table 3.1). Opening it starts breaks. */
class MainActivity : FlutterActivity() {
  private val app
    get() = application as BlinkApplication

  private var pendingNotificationResult: ((Result<Boolean>) -> Unit)? = null

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // A launch ends a Quit (FR-BG-18).
    ServiceState(this).quit = false
    if (!BreakService.running) BreakService.start(this)
  }

  override fun provideFlutterEngine(context: Context): FlutterEngine =
    app.engineGroup.createAndRunDefaultEngine(context)

  override fun shouldDestroyEngineWithHost(): Boolean = true

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    app.hub.attachUi(messenger)
    SystemApi.setUp(messenger, System())
  }

  override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
    val messenger = flutterEngine.dartExecutor.binaryMessenger
    SystemApi.setUp(messenger, null)
    app.hub.detachUi(messenger)
    super.cleanUpFlutterEngine(flutterEngine)
  }

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<out String>,
    grantResults: IntArray,
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode != REQUEST_NOTIFICATIONS) return
    val granted = grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED
    pendingNotificationResult?.invoke(Result.success(granted))
    pendingNotificationResult = null
  }

  private fun notificationsGranted(): Boolean =
    Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
      ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) ==
        PackageManager.PERMISSION_GRANTED

  private inner class System : SystemApi {
    override fun permissions(): PermissionState =
      PermissionState(
        notificationsRequired = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU,
        notifications = notificationsGranted(),
        overlay = Settings.canDrawOverlays(this@MainActivity),
        batteryExempt =
          getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName),
      )

    override fun requestNotifications(callback: (Result<Boolean>) -> Unit) {
      if (notificationsGranted()) {
        callback(Result.success(true))
        return
      }
      pendingNotificationResult?.invoke(Result.success(false))
      pendingNotificationResult = callback
      requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFICATIONS)
    }

    override fun openNotificationSettings() =
      startActivity(
        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
          .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
      )

    override fun openOverlaySettings() =
      startActivity(
        Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, "package:$packageName".toUri())
      )

    override fun openBatterySettings() =
      startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))

    override fun appInfo(): AppInfo {
      val info = packageManager.getPackageInfo(packageName, 0)
      return AppInfo(
        versionName = info.versionName.orEmpty(),
        versionCode = PackageInfoCompat.getLongVersionCode(info),
        manufacturer = Build.MANUFACTURER,
        sdkInt = Build.VERSION.SDK_INT.toLong(),
      )
    }

    override fun initialRoute(): String = intent.getStringExtra(EXTRA_ROUTE) ?: "home"
  }

  companion object {
    const val EXTRA_ROUTE = "route"
    private const val REQUEST_NOTIFICATIONS = 1
  }
}
