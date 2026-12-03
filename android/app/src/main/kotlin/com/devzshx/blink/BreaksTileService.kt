package com.devzshx.blink

import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/**
 * Quick Settings tile "Breaks" (PRD FR-UI-11): active when enabled, the
 * compact status as subtitle, tap toggles Enable or Disable indefinitely,
 * long-press opens Settings (MainActivity handles the preferences intent).
 */
class BreaksTileService : TileService() {
  private val app
    get() = application as BlinkApplication

  override fun onStartListening() {
    super.onStartListening()
    render()
  }

  override fun onClick() {
    super.onClick()
    val enabled = app.hub.lastStatus?.breaksEnabled ?: false
    val control = if (enabled) Notifier.CONTROL_DISABLE else Notifier.CONTROL_ENABLE
    if (!Controls.dispatch(this, control, null)) {
      // Android refused a background start: the notice resumes from a tap.
      Notifier(this).apply {
        createChannels()
        stoppedNotice()
      }
    }
  }

  private fun render() {
    val tile = qsTile ?: return
    val status = app.hub.lastStatus
    tile.label = "Breaks"
    tile.state = if (status?.breaksEnabled == true) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
      tile.subtitle = status?.compactText ?: status?.headline
    }
    tile.updateTile()
  }
}
