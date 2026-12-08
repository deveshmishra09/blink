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
import android.service.quicksettings.TileService
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.core.content.edit
import androidx.core.content.pm.PackageInfoCompat
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import com.devzshx.blink.pigeon.AppInfo
import com.devzshx.blink.pigeon.PermissionState
import com.devzshx.blink.pigeon.SystemApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import java.io.File

/** Settings, onboarding and Home (PRD Table 3.1). Opening it starts breaks. */
class MainActivity : FlutterActivity() {
  private val app
    get() = application as BlinkApplication

  private var pendingNotificationResult: ((Result<Boolean>) -> Unit)? = null

  /** Route asked for by the last intent, handed to Dart once. */
  private var pendingRoute: String? = null
  private var pendingOpen: ((Result<String?>) -> Unit)? = null
  private var pendingSave: ((Result<Boolean>) -> Unit)? = null
  private var pendingSaveContent: String? = null

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // A launch ends a Quit (FR-BG-18).
    ServiceState(this).quit = false
    if (!BreakService.running) BreakService.start(this)
    pendingRoute = routeOf(intent)
    debugPinWidget(intent)
    hideNavigationBar()
  }

  /** The bar comes back after a swipe or a dialog: hide it again when Blink has the screen. */
  override fun onWindowFocusChanged(hasFocus: Boolean) {
    super.onWindowFocusChanged(hasFocus)
    if (hasFocus) hideNavigationBar()
  }

  /**
   * Hides the navigation (gesture) bar while Blink is open; the status bar stays. A deliberate swipe in from the
   * edge shows it for a moment, as in full-screen apps.
   */
  private fun hideNavigationBar() {
    WindowCompat.getInsetsController(window, window.decorView).apply {
      systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
      hide(WindowInsetsCompat.Type.navigationBars())
    }
  }

  /** singleTask: a tile long-press or notification tap while open. */
  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    setIntent(intent)
    pendingRoute = routeOf(intent)
    debugPinWidget(intent)
  }

  /**
   * Debug builds only, for device checks: `am start -n …/.MainActivity
   * --es debugPinWidget NEXT` asks the launcher to add that widget.
   */
  private fun debugPinWidget(intent: Intent) {
    if (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE == 0) return
    intent.getStringExtra("debugPinWidget")?.let { Widgets.pin(this, it) }
  }

  private fun routeOf(intent: Intent): String =
    when {
      intent.action == TileService.ACTION_QS_TILE_PREFERENCES -> "settings"
      else -> intent.getStringExtra(EXTRA_ROUTE) ?: "home"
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

  override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
    super.onActivityResult(requestCode, resultCode, data)
    val uri = data?.data.takeIf { resultCode == RESULT_OK }
    when (requestCode) {
      REQUEST_OPEN -> {
        val text = uri?.let { u -> contentResolver.openInputStream(u)?.use { it.readBytes().decodeToString() } }
        pendingOpen?.invoke(Result.success(text))
        pendingOpen = null
      }
      REQUEST_SAVE -> {
        val content = pendingSaveContent
        val saved =
          uri != null && content != null &&
            contentResolver.openOutputStream(uri, "wt")?.use { it.write(content.toByteArray()) } != null
        pendingSave?.invoke(Result.success(saved))
        pendingSave = null
        pendingSaveContent = null
      }
    }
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
        batteryRestricted = batteryRestricted(),
      )

    private fun batteryRestricted(): Boolean =
      Build.VERSION.SDK_INT >= Build.VERSION_CODES.P &&
        getSystemService(android.app.ActivityManager::class.java).isBackgroundRestricted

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

    // Restricted is lifted on Blink's own App info page (Battery); otherwise the exemption list.
    override fun openBatterySettings() =
      startActivity(
        if (batteryRestricted()) {
          Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, "package:$packageName".toUri())
        } else {
          Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
        }
      )

    override fun openUrl(url: String): Boolean =
      try {
        startActivity(
          Intent(Intent.ACTION_VIEW, url.toUri()).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
        true
      } catch (_: android.content.ActivityNotFoundException) {
        false
      }

    override fun appInfo(): AppInfo {
      val info = packageManager.getPackageInfo(packageName, 0)
      return AppInfo(
        versionName = info.versionName.orEmpty(),
        versionCode = PackageInfoCompat.getLongVersionCode(info),
        manufacturer = Build.MANUFACTURER,
        sdkInt = Build.VERSION.SDK_INT.toLong(),
      )
    }

    override fun initialRoute(): String = (pendingRoute ?: "home").also { pendingRoute = null }

    override fun openJsonDocument(callback: (Result<String?>) -> Unit) {
      pendingOpen?.invoke(Result.success(null))
      pendingOpen = callback
      startActivityForResult(
        Intent(Intent.ACTION_OPEN_DOCUMENT)
          .addCategory(Intent.CATEGORY_OPENABLE)
          .setType("application/json"),
        REQUEST_OPEN,
      )
    }

    override fun saveJsonDocument(
      fileName: String,
      content: String,
      callback: (Result<Boolean>) -> Unit,
    ) {
      pendingSave?.invoke(Result.success(false))
      pendingSave = callback
      pendingSaveContent = content
      startActivityForResult(
        Intent(Intent.ACTION_CREATE_DOCUMENT)
          .addCategory(Intent.CATEGORY_OPENABLE)
          .setType("application/json")
          .putExtra(Intent.EXTRA_TITLE, fileName),
        REQUEST_SAVE,
      )
    }

    private val promptPrefs
      get() = getSharedPreferences("prompts", MODE_PRIVATE)

    override fun promptState(): String? = promptPrefs.getString("state", null)

    override fun canPinWidgets(): Boolean =
      android.appwidget.AppWidgetManager.getInstance(this@MainActivity).isRequestPinAppWidgetSupported

    override fun pinWidget(kind: String): Boolean = Widgets.pin(this@MainActivity, kind)

    override fun placedWidgets(): List<String> = Widgets.placed(this@MainActivity)

    override fun savePromptState(json: String) = promptPrefs.edit { putString("state", json) }

    override fun shareFiles(paths: List<String>) {
      val authority = "$packageName.files"
      val uris =
        ArrayList(paths.map { FileProvider.getUriForFile(this@MainActivity, authority, File(it)) })
      val send =
        Intent(Intent.ACTION_SEND_MULTIPLE)
          .setType("text/plain")
          .putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
          .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
      startActivity(Intent.createChooser(send, "Share logs"))
    }
  }

  companion object {
    const val EXTRA_ROUTE = "route"
    private const val REQUEST_NOTIFICATIONS = 1
    private const val REQUEST_OPEN = 2
    private const val REQUEST_SAVE = 3
  }
}
