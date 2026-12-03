package com.devzshx.blink

import android.app.Application
import io.flutter.embedding.engine.FlutterEngineGroup
import kotlinx.coroutines.MainScope

/** Owns the engine group and the hub for the whole process (PRD Table 3.1). */
class BlinkApplication : Application() {
  lateinit var engineGroup: FlutterEngineGroup
    private set

  lateinit var hub: EngineHub
    private set

  override fun onCreate() {
    super.onCreate()
    engineGroup = FlutterEngineGroup(this)
    hub = EngineHub(this, MainScope())
  }
}
