package com.devzshx.blink

import com.devzshx.blink.pigeon.FlutterError
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull

/**
 * Holds calls to the engine isolate until it has signalled ready
 * (PRD 3.4): commands sent while the service is starting are queued, and
 * a call still waiting after [timeoutMs] fails with `engine-timeout`.
 */
class ReadyGate(
  private val scope: CoroutineScope,
  private val timeoutMs: Long = 10_000,
  private val log: (String) -> Unit,
) {
  private var ready = CompletableDeferred<Unit>()

  val isOpen: Boolean
    get() = ready.isCompleted

  /** The engine is ready: run everything queued, and later calls at once. */
  fun open() {
    ready.complete(Unit)
  }

  /** The engine stopped: queue calls again until the next [open]. */
  fun close() {
    if (ready.isCompleted) ready = CompletableDeferred()
  }

  fun <T> run(name: String, block: suspend () -> T, done: (Result<T>) -> Unit) {
    val waitFor = ready
    scope.launch {
      val opened = withTimeoutOrNull(timeoutMs) { waitFor.await() } != null
      if (!opened) {
        log("Engine not ready after ${timeoutMs}ms, $name failed")
        done(Result.failure(FlutterError("engine-timeout", "Engine not ready", name)))
        return@launch
      }
      val result =
        try {
          Result.success(block())
        } catch (e: CancellationException) {
          throw e
        } catch (e: Exception) {
          log("$name failed: $e")
          Result.failure(e)
        }
      done(result)
    }
  }
}
