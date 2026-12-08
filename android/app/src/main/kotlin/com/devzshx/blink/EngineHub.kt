package com.devzshx.blink

import android.content.Context
import android.util.Log
import com.devzshx.blink.pigeon.EngineCommandHandler
import com.devzshx.blink.pigeon.EngineCommands
import com.devzshx.blink.pigeon.FlutterError
import com.devzshx.blink.pigeon.OverlayAction
import com.devzshx.blink.pigeon.OverlayCommand
import com.devzshx.blink.pigeon.PlatformSignals
import com.devzshx.blink.pigeon.StatusMessage
import com.devzshx.blink.pigeon.UiEvents
import io.flutter.plugin.common.BinaryMessenger
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch

/**
 * Routes traffic between Flutter engines (PRD 3.4), as `ipcMain` and
 * `sendIpc` do on desktop. UI commands go to the engine isolate, starting
 * the service and waiting for it when needed; engine events go to every
 * attached UI engine.
 */
class EngineHub(private val context: Context, private val scope: CoroutineScope) : EngineCommands {
  private val gate = ReadyGate(scope) { Log.w(TAG, it) }
  private var handler: EngineCommandHandler? = null
  private var signals: PlatformSignals? = null
  private val uiEngines = LinkedHashMap<BinaryMessenger, UiEvents>()

  /** Latest status, sent to UI engines as they attach. */
  var lastStatus: StatusMessage? = null
    private set

  // ---- engine isolate ---------------------------------------------------

  fun attachEngine(messenger: BinaryMessenger) {
    handler = EngineCommandHandler(messenger)
    signals = PlatformSignals(messenger)
  }

  fun engineReady() = gate.open()

  fun detachEngine() {
    gate.close()
    handler = null
    signals = null
  }

  /** Delivers a platform signal once the engine is ready; never starts it. */
  fun signal(name: String, block: suspend PlatformSignals.() -> Unit) =
    gate.run(name, { requireNotNull(signals) { "engine detached" }.block() }) {}

  // ---- UI engines -------------------------------------------------------

  fun attachUi(messenger: BinaryMessenger) {
    EngineCommands.setUp(messenger, this)
    val events = UiEvents(messenger)
    uiEngines[messenger] = events
    lastStatus?.let { status -> deliver(events, "onStatus") { onStatus(status) } }
  }

  fun detachUi(messenger: BinaryMessenger) {
    EngineCommands.setUp(messenger, null)
    uiEngines.remove(messenger)
  }

  fun broadcastStatus(status: StatusMessage) {
    lastStatus = status
    broadcast("onStatus") { onStatus(status) }
  }

  fun broadcastOverlay(command: OverlayCommand) = broadcast("onOverlay") { onOverlay(command) }

  fun broadcastOverlayHidden() = broadcast("onOverlayHidden") { onOverlayHidden() }

  fun broadcastOverlayClosing() = broadcast("onOverlayClosing") { onOverlayClosing() }

  private fun broadcast(name: String, block: suspend UiEvents.() -> Unit) {
    for (events in uiEngines.values.toList()) deliver(events, name, block)
  }

  /** A UI engine that has not registered its listener yet misses the event. */
  private fun deliver(events: UiEvents, name: String, block: suspend UiEvents.() -> Unit) {
    scope.launch {
      try {
        events.block()
      } catch (e: FlutterError) {
        Log.d(TAG, "UI engine did not take $name: ${e.code}")
      }
    }
  }

  // ---- EngineCommands, forwarded to the engine isolate -----------------

  private fun <T> forward(
    name: String,
    callback: (Result<T>) -> Unit,
    block: suspend EngineCommandHandler.() -> T,
  ) {
    // After a Quit nothing the closing screen still asks for (a status
    // read, a settings refresh) may start the service again; only a new
    // launch clears the flag (MainActivity.onCreate).
    if (ServiceState(context).quit) {
      callback(Result.failure(FlutterError("quit", "Blink was quit", null)))
      return
    }
    if (!BreakService.running) BreakService.start(context)
    gate.run(name, { requireNotNull(handler) { "engine detached" }.block() }, callback)
  }

  override fun getSettingsJson(callback: (Result<String>) -> Unit) =
    forward("getSettingsJson", callback) { getSettingsJson() }

  override fun saveSettingsJson(json: String, callback: (Result<Unit>) -> Unit) =
    forward("saveSettingsJson", callback) { saveSettingsJson(json) }

  override fun getAppInitialized(callback: (Result<Boolean>) -> Unit) =
    forward("getAppInitialized", callback) { getAppInitialized() }

  override fun setAppInitialized(callback: (Result<Unit>) -> Unit) =
    forward("setAppInitialized", callback) { setAppInitialized() }

  override fun getStatus(callback: (Result<StatusMessage>) -> Unit) =
    forward("getStatus", callback) { getStatus() }

  override fun startBreakNow(callback: (Result<Unit>) -> Unit) =
    forward("startBreakNow", callback) { startBreakNow() }

  override fun enableBreaks(callback: (Result<Unit>) -> Unit) =
    forward("enableBreaks", callback) { enableBreaks() }

  override fun disableBreaks(minutes: Long?, callback: (Result<Unit>) -> Unit) =
    forward("disableBreaks", callback) { disableBreaks(minutes) }

  override fun disableRestOfDay(callback: (Result<Unit>) -> Unit) =
    forward("disableRestOfDay", callback) { disableRestOfDay() }

  override fun overlayAction(action: OverlayAction, callback: (Result<Unit>) -> Unit) =
    forward("overlayAction", callback) { overlayAction(action) }

  override fun previewSound(soundType: String, volume: Double, callback: (Result<Unit>) -> Unit) =
    forward("previewSound", callback) { previewSound(soundType, volume) }

  override fun importSettingsJson(json: String, callback: (Result<String>) -> Unit) =
    forward("importSettingsJson", callback) { importSettingsJson(json) }

  override fun exportSettingsJson(callback: (Result<String>) -> Unit) =
    forward("exportSettingsJson", callback) { exportSettingsJson() }

  override fun logFiles(callback: (Result<List<String>>) -> Unit) =
    forward("logFiles", callback) { logFiles() }

  override fun quit(callback: (Result<Unit>) -> Unit) = forward("quit", callback) { quit() }

  private companion object {
    const val TAG = "BlinkHub"
  }
}
