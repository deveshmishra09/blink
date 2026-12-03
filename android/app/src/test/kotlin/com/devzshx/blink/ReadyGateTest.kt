package com.devzshx.blink

import com.devzshx.blink.pigeon.FlutterError
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.test.TestScope
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.runCurrent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

@OptIn(ExperimentalCoroutinesApi::class)
class ReadyGateTest {
  private val logs = mutableListOf<String>()
  private val scope = TestScope()
  private val gate = ReadyGate(scope, timeoutMs = 10_000) { logs += it }

  @Test
  fun queuedCallsRunInOrderWhenOpened() {
    val results = mutableListOf<Int>()
    gate.run("a", { 1 }) { results += it.getOrThrow() }
    gate.run("b", { 2 }) { results += it.getOrThrow() }
    scope.runCurrent()
    assertEquals(emptyList<Int>(), results)
    gate.open()
    scope.runCurrent()
    assertEquals(listOf(1, 2), results)
  }

  @Test
  fun callsAfterOpenRunAtOnce() {
    gate.open()
    var value = 0
    gate.run("a", { 5 }) { value = it.getOrThrow() }
    scope.runCurrent()
    assertEquals(5, value)
  }

  @Test
  fun timesOutAfterTenSecondsAndLogs() {
    var failure: Throwable? = null
    gate.run("getStatus", { 1 }) { failure = it.exceptionOrNull() }
    scope.advanceTimeBy(9_999)
    scope.runCurrent()
    assertEquals(null, failure)
    scope.advanceTimeBy(2)
    scope.runCurrent()
    assertEquals("engine-timeout", (failure as FlutterError).code)
    assertEquals(listOf("Engine not ready after 10000ms, getStatus failed"), logs)
  }

  @Test
  fun closeQueuesAgain() {
    gate.open()
    gate.close()
    assertTrue(!gate.isOpen)
    var ran = false
    gate.run("a", { ran = true }) {}
    scope.runCurrent()
    assertTrue(!ran)
    gate.open()
    scope.runCurrent()
    assertTrue(ran)
  }

  @Test
  fun failuresAreReportedAndLogged() {
    gate.open()
    var error: Throwable? = null
    gate.run("save", { throw IllegalStateException("boom") }) { error = it.exceptionOrNull() }
    scope.runCurrent()
    assertEquals("boom", error!!.message)
    assertEquals(listOf("save failed: java.lang.IllegalStateException: boom"), logs)
  }
}
