package com.devzshx.blink

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.edit
import org.json.JSONObject

/**
 * Blink's six home-screen widgets (approved proposal 2): A Next break,
 * B Mascot, C Quick bar, D Quiet, E Toggle, F Day.
 *
 * The engine computes what they show (lib/domain/widget_model.dart) and
 * sends it with every status change; [Widgets.publish] keeps the last model
 * in preferences, so a widget added later or after a restart renders at
 * once, and redraws only when it changed. Every button works without
 * opening the app: it starts the service with a control, as the status
 * notification's actions do. A tap elsewhere opens Blink on Home.
 */
object Widgets {
  private const val PREFS = "widgets"
  private const val KEY_MODEL = "model"
  private const val KEY_STOPPED = "stopped"

  /** A layout and the smallest size (dp) it is drawn at. */
  class Variant(val width: Float, val height: Float, val layout: Int)

  /**
   * Each widget resizes: its layouts share view ids, and the one drawn is
   * the largest that fits (Android 12+ picks it as the widget is resized;
   * before that, [BlinkWidgetProvider.onAppWidgetOptionsChanged] does).
   * [layout] is the default, for an unknown size.
   */
  enum class Kind(val provider: Class<out AppWidgetProvider>, val layout: Int, vararg val variants: Variant) {
    NEXT(
      NextBreakWidget::class.java,
      R.layout.widget_next,
      Variant(40f, 40f, R.layout.widget_next_small),
      Variant(110f, 110f, R.layout.widget_next),
      Variant(250f, 40f, R.layout.widget_next_row),
      Variant(250f, 110f, R.layout.widget_next_wide),
    ),
    MASCOT(
      MascotWidget::class.java,
      R.layout.widget_mascot,
      Variant(40f, 40f, R.layout.widget_mascot_small),
      Variant(110f, 110f, R.layout.widget_mascot),
      Variant(250f, 40f, R.layout.widget_mascot_row),
      Variant(250f, 110f, R.layout.widget_mascot_wide),
    ),
    BAR(
      QuickBarWidget::class.java,
      R.layout.widget_bar,
      Variant(110f, 40f, R.layout.widget_bar_small),
      Variant(250f, 40f, R.layout.widget_bar),
    ),
    QUIET(
      QuietWidget::class.java,
      R.layout.widget_quiet,
      Variant(250f, 40f, R.layout.widget_quiet_wide),
      Variant(110f, 110f, R.layout.widget_quiet),
      Variant(250f, 110f, R.layout.widget_quiet),
    ),
    TOGGLE(
      ToggleWidget::class.java,
      R.layout.widget_toggle,
      Variant(40f, 40f, R.layout.widget_toggle),
      Variant(110f, 40f, R.layout.widget_toggle_wide),
    ),
    DAY(
      DayWidget::class.java,
      R.layout.widget_day,
      Variant(110f, 40f, R.layout.widget_day_small),
      Variant(250f, 40f, R.layout.widget_day),
    ),
  }

  /** A new model from the engine; redraws every widget if it changed. */
  fun publish(context: Context, json: String?) {
    if (json == null) return
    val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    if (prefs.getString(KEY_MODEL, null) == json && !prefs.getBoolean(KEY_STOPPED, false)) return
    prefs.edit {
      putString(KEY_MODEL, json)
      putBoolean(KEY_STOPPED, false)
    }
    updateAll(context)
  }

  /** The service stopped (quit, or refused by Android): say so on every widget. */
  fun stopped(context: Context) {
    val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    if (prefs.getBoolean(KEY_STOPPED, false)) return
    prefs.edit { putBoolean(KEY_STOPPED, true) }
    updateAll(context)
  }

  /** Asks the launcher to add [kind]; its success callback toasts nothing, Blink checks on resume. */
  fun pin(context: Context, kind: String): Boolean {
    val k = Kind.entries.firstOrNull { it.name == kind } ?: return false
    val manager = AppWidgetManager.getInstance(context)
    if (!manager.isRequestPinAppWidgetSupported) return false
    return manager.requestPinAppWidget(ComponentName(context, k.provider), null, null)
  }

  /** One entry per widget on the home screen, by kind (a kind twice if placed twice). */
  fun placed(context: Context): List<String> {
    val manager = AppWidgetManager.getInstance(context)
    return Kind.entries.flatMap { k ->
      List(manager.getAppWidgetIds(ComponentName(context, k.provider)).size) { k.name }
    }
  }

  fun updateAll(context: Context) {
    for (kind in Kind.entries) update(context, kind)
  }

  fun update(context: Context, kind: Kind, ids: IntArray? = null) {
    val manager = AppWidgetManager.getInstance(context)
    val targets = ids ?: manager.getAppWidgetIds(ComponentName(context, kind.provider))
    if (targets.isEmpty()) return
    val m = model(context)
    for (id in targets) manager.updateAppWidget(id, views(context, kind, m, manager, id))
  }

  private fun views(context: Context, kind: Kind, m: Model, manager: AppWidgetManager, id: Int): RemoteViews {
    if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
      return RemoteViews(
        kind.variants.associate { android.util.SizeF(it.width, it.height) to render(context, kind, m, it.layout) }
      )
    }
    // Before Android 12: the widget's current size from its options.
    val o = manager.getAppWidgetOptions(id)
    val w = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0).toFloat()
    val h = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0).toFloat()
    val fit =
      kind.variants.filter { it.width <= w && it.height <= h }.maxByOrNull { it.width * it.height }
    return render(context, kind, m, fit?.layout ?: kind.layout)
  }

  private fun model(context: Context): Model {
    val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
    val json = prefs.getString(KEY_MODEL, null)?.let { runCatching { JSONObject(it) }.getOrNull() }
    return Model(json, stopped = json == null || prefs.getBoolean(KEY_STOPPED, false))
  }

  /** The engine's model, or "stopped" when there is none or the service is off. */
  class Model(private val json: JSONObject?, val stopped: Boolean) {
    private fun s(k: String) = json?.optString(k).orEmpty()

    val mode = if (stopped) "stopped" else s("mode")
    val minutes: Int? = json?.takeUnless { it.isNull("minutes") }?.optInt("minutes")
    val fraction = json?.optDouble("fraction", 0.0)?.toFloat() ?: 0f
    val nextAt = s("nextAt")
    val rhythm = s("rhythm")
    val backAt = s("backAt")
    val headline = if (stopped) "Blink stopped" else s("headline")
    val dayTitle = if (stopped) "Blink stopped" else s("dayTitle")
    val daySub = if (stopped) "Tap to open" else s("daySub")
    val canStart = !stopped && json?.optBoolean("canStart") == true
    val enabled = !stopped && json?.optBoolean("enabled") == true
    val accent = json?.optLong("accent", 0xFFA9C2A0)?.toInt() ?: 0xFFA9C2A0.toInt()
    val onAccent = json?.optLong("onAccent", 0xFF11200F)?.toInt() ?: 0xFF11200F.toInt()
    val theme = s("theme")
  }

  private class Palette(dark: Boolean) {
    val bg = if (dark) R.drawable.widget_bg_dark else R.drawable.widget_bg_light
    val bar = if (dark) R.drawable.widget_bar_dark else R.drawable.widget_bar_light
    val toggle = if (dark) R.drawable.widget_toggle_dark else R.drawable.widget_toggle_light
    val text1 = if (dark) 0xFFFAFAFA.toInt() else 0xFF09090B.toInt()
    val text2 = if (dark) 0xFFA1A1AA.toInt() else 0xFF71717A.toInt()
    val muted = if (dark) 0xFF27272A.toInt() else 0xFFF4F4F5.toInt()
    val solid = if (dark) 0xFFFAFAFA.toInt() else 0xFF18181B.toInt()
    val onSolid = if (dark) 0xFF18181B.toInt() else 0xFFFAFAFA.toInt()
  }

  private fun dark(context: Context, theme: String): Boolean =
    when (theme) {
      "DARK" -> true
      "LIGHT" -> false
      else ->
        (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
          Configuration.UI_MODE_NIGHT_YES
    }

  fun render(context: Context, kind: Kind, m: Model, layout: Int = kind.layout): RemoteViews {
    val p = Palette(dark(context, m.theme))
    // Views a smaller layout lacks are skipped: RemoteViews ignores an
    // action whose view id is not in the layout.
    val v = RemoteViews(context.packageName, layout)
    val open = openApp(context)
    v.setOnClickPendingIntent(R.id.root, open)
    fun tint(id: Int, color: Int) = v.setInt(id, "setColorFilter", color)
    fun show(id: Int, on: Boolean) = v.setViewVisibility(id, if (on) View.VISIBLE else View.GONE)
    // Paused or stopped: the button turns breaks back on (stopped: opens Blink).
    val resume = if (m.stopped) open else control(context, Notifier.CONTROL_ENABLE, null)

    when (kind) {
      Kind.NEXT -> {
        v.setImageViewResource(R.id.bg, p.bg)
        v.setImageViewBitmap(R.id.arc, arc(context, m.fraction, p.muted, m.accent, m.mode == "counting"))
        val (big, cap) =
          when (m.mode) {
            "counting" -> (m.minutes?.toString() ?: "–") to "min to break"
            "breaking" -> "Now" to "break in progress"
            "stopped" -> "–" to "Blink stopped"
            "outside" -> "–" to m.headline
            else -> "Off" to m.headline
          }
        v.setTextViewText(R.id.big, big)
        v.setTextColor(R.id.big, p.text1)
        v.setTextViewText(R.id.cap, cap)
        v.setTextColor(R.id.cap, p.text2)
        // Wide layout only.
        v.setTextViewText(R.id.title, m.headline)
        v.setTextColor(R.id.title, p.text1)
        v.setTextViewText(
          R.id.sub,
          when (m.mode) {
            "stopped" -> "Tap to open"
            "counting" -> "Next at ${m.nextAt} · ${m.rhythm.removePrefix("Every ")}"
            else -> m.rhythm
          },
        )
        v.setTextColor(R.id.sub, p.text2)
        val paused = m.mode == "paused" || m.mode == "offToday" || m.stopped
        show(R.id.btn, (m.canStart && m.enabled) || paused)
        v.setTextViewText(R.id.btn_text, if (m.stopped) "Open" else if (paused) "Resume" else "Start now")
        tint(R.id.btn_bg, p.solid)
        v.setTextColor(R.id.btn_text, p.onSolid)
        v.setOnClickPendingIntent(
          R.id.btn,
          if (paused) resume else control(context, Notifier.CONTROL_START_BREAK_NOW, null),
        )
      }
      Kind.MASCOT -> {
        v.setImageViewResource(R.id.bg, p.bg)
        v.setImageViewResource(
          R.id.mascot,
          if (m.enabled) R.drawable.widget_mascot_awake else R.drawable.widget_mascot_asleep,
        )
        v.setTextViewText(
          R.id.title,
          when {
            m.mode == "counting" && m.nextAt.isNotEmpty() -> "Next at ${m.nextAt}"
            // Short: B's line is narrow.
            m.backAt.isNotEmpty() && !m.enabled -> "Back at ${m.backAt}"
            else -> m.headline
          },
        )
        v.setTextColor(R.id.title, p.text1)
        val (sub, tap) =
          when {
            m.stopped -> "Tap to open" to open
            !m.enabled -> "Tap to wake me" to resume
            m.canStart -> "Tap me for a break" to control(context, Notifier.CONTROL_START_BREAK_NOW, null)
            else -> "Tap to open" to open
          }
        v.setTextViewText(R.id.sub, sub)
        v.setTextColor(R.id.sub, p.text2)
        v.setOnClickPendingIntent(R.id.root, tap)
      }
      Kind.BAR -> {
        v.setImageViewResource(R.id.bg, p.bar)
        v.setTextViewText(R.id.title, m.headline)
        v.setTextColor(R.id.title, p.text1)
        v.setTextViewText(R.id.sub, if (m.stopped) "Tap to open" else m.rhythm)
        v.setTextColor(R.id.sub, p.text2)
        show(R.id.pause, !m.stopped)
        tint(R.id.pause_bg, p.muted)
        tint(R.id.pause_icon, p.text1)
        v.setImageViewResource(R.id.pause_icon, if (m.enabled) R.drawable.ic_w_pause else R.drawable.ic_w_play)
        v.setContentDescription(R.id.pause, if (m.enabled) "Pause breaks for 1 hour" else "Resume breaks")
        v.setOnClickPendingIntent(
          R.id.pause,
          if (m.enabled) control(context, Notifier.CONTROL_DISABLE, 60) else resume,
        )
        // While paused the first button resumes; one play button is enough.
        show(R.id.start, m.canStart && m.enabled)
        tint(R.id.start_bg, m.accent)
        tint(R.id.start_icon, m.onAccent)
        v.setOnClickPendingIntent(R.id.start, control(context, Notifier.CONTROL_START_BREAK_NOW, null))
      }
      Kind.QUIET -> {
        v.setImageViewResource(R.id.bg, p.bg)
        val quiet = !m.enabled
        tint(R.id.well_bg, p.muted)
        tint(R.id.well_icon, p.text1)
        v.setTextColor(R.id.title, p.text1)
        v.setTextViewText(R.id.sub, if (m.stopped) "Blink stopped" else if (quiet) "Breaks paused" else "Pause breaks for")
        v.setTextColor(R.id.sub, p.text2)
        show(R.id.choices, !quiet)
        show(R.id.paused, quiet)
        for ((tile, minutes) in listOf(R.id.q30 to 30, R.id.q60 to 60)) {
          v.setOnClickPendingIntent(tile, control(context, Notifier.CONTROL_DISABLE, minutes))
        }
        for (bg in listOf(R.id.q30_bg, R.id.q60_bg)) tint(bg, p.muted)
        for (t in listOf(R.id.q30_value, R.id.q60_value)) v.setTextColor(t, p.text1)
        for (t in listOf(R.id.q30_unit, R.id.q60_unit)) v.setTextColor(t, p.text2)
        v.setTextColor(R.id.qday_value, m.onAccent)
        tint(R.id.qday_bg, m.accent)
        tint(R.id.qday_icon, m.onAccent)
        v.setTextColor(R.id.qday_unit, m.onAccent)
        v.setOnClickPendingIntent(R.id.qday, control(context, Controls.CONTROL_REST_OF_DAY, null))
        val back = m.backAt
        v.setTextViewText(
          R.id.back_label,
          when {
            back.isEmpty() -> "Paused"
            back.first().isDigit() -> "Back at"
            else -> "Back"
          },
        )
        v.setTextColor(R.id.back_label, p.text2)
        val backText = if (m.stopped) "Off" else back.ifEmpty { "Until you resume" }
        // The one-row layout has no label line: say it in one.
        v.setTextViewText(
          R.id.back_at,
          if (layout == R.layout.widget_quiet_wide && back.isNotEmpty() && !m.stopped) {
            if (back.first().isDigit()) "Back at $back" else "Back $back"
          } else {
            backText
          },
        )
        v.setTextColor(R.id.back_at, p.text1)
        tint(R.id.resume_bg, m.accent)
        v.setTextColor(R.id.resume_text, m.onAccent)
        v.setTextViewText(R.id.resume_text, if (m.stopped) "Open Blink" else "Resume now")
        v.setOnClickPendingIntent(R.id.resume, resume)
      }
      Kind.TOGGLE -> {
        val on = m.enabled
        if (on) {
          v.setImageViewResource(R.id.bg, R.drawable.widget_fill_26)
          tint(R.id.bg, m.accent)
        } else {
          v.setImageViewResource(R.id.bg, p.toggle)
          tint(R.id.bg, 0)
        }
        val fg = if (on) m.onAccent else p.text2
        tint(R.id.icon, fg)
        v.setTextColor(R.id.label, fg)
        v.setTextColor(R.id.name, if (on) m.onAccent else p.text1)
        v.setTextViewText(
          R.id.label,
          when {
            m.stopped -> "Stopped"
            m.mode == "counting" && m.minutes != null -> "${m.minutes} min"
            m.mode == "breaking" -> "Break"
            on -> "On"
            else -> "Paused"
          },
        )
        v.setContentDescription(R.id.root, if (on) "Breaks on, tap to pause" else "Breaks paused, tap to resume")
        v.setOnClickPendingIntent(
          R.id.root,
          if (on) control(context, Notifier.CONTROL_DISABLE, null) else resume,
        )
      }
      Kind.DAY -> {
        v.setImageViewResource(R.id.bg, p.bar)
        tint(R.id.icon, p.text1)
        v.setTextViewText(R.id.title, m.dayTitle)
        v.setTextColor(R.id.title, p.text1)
        v.setTextViewText(R.id.sub, m.daySub)
        v.setTextColor(R.id.sub, p.text2)
        val on = m.enabled
        show(R.id.chip, true)
        v.setTextViewText(R.id.chip_text, if (m.stopped) "Open" else if (on) "Off today" else "Turn on")
        tint(R.id.chip_bg, if (on) p.solid else m.accent)
        v.setTextColor(R.id.chip_text, if (on) p.onSolid else m.onAccent)
        v.setOnClickPendingIntent(
          R.id.chip,
          if (on) control(context, Controls.CONTROL_REST_OF_DAY, null) else resume,
        )
      }
    }
    return v
  }

  /** A's 270° arc: the track, then the counted share in the accent. */
  private fun arc(context: Context, fraction: Float, track: Int, accent: Int, lit: Boolean): Bitmap {
    val size = (120 * context.resources.displayMetrics.density).toInt()
    val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
    val c = Canvas(bmp)
    val stroke = size * 9f / 132f
    val paint =
      Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = stroke
        strokeCap = Paint.Cap.ROUND
      }
    val inset = stroke / 2 + size * 4f / 132f
    val box = RectF(inset, inset, size - inset, size - inset)
    paint.color = track
    c.drawArc(box, 135f, 270f, false, paint)
    if (lit && fraction > 0f) {
      paint.color = accent
      c.drawArc(box, 135f, 270f * fraction.coerceIn(0f, 1f), false, paint)
    }
    return bmp
  }

  private fun openApp(context: Context): PendingIntent =
    PendingIntent.getActivity(
      context,
      REQUEST_OPEN,
      Intent(context, MainActivity::class.java)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        .putExtra(MainActivity.EXTRA_ROUTE, "home"),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

  /** The same controls as the status notification's actions. */
  private fun control(context: Context, action: String, minutes: Int?): PendingIntent =
    PendingIntent.getForegroundService(
      context,
      REQUEST_BASE + (action.hashCode() * 31 + (minutes ?: -1)),
      BreakService.controlIntent(context, action, minutes),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )

  private const val REQUEST_OPEN = 7100
  private const val REQUEST_BASE = 7200
}

/** One provider per widget; all of them draw through [Widgets]. */
abstract class BlinkWidgetProvider(private val kind: Widgets.Kind) : AppWidgetProvider() {
  override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
    Widgets.update(context, kind, ids)

  /** Resized (before Android 12, the layout is picked here). */
  override fun onAppWidgetOptionsChanged(
    context: Context,
    manager: AppWidgetManager,
    id: Int,
    options: android.os.Bundle,
  ) = Widgets.update(context, kind, intArrayOf(id))
}

class NextBreakWidget : BlinkWidgetProvider(Widgets.Kind.NEXT)

class MascotWidget : BlinkWidgetProvider(Widgets.Kind.MASCOT)

class QuickBarWidget : BlinkWidgetProvider(Widgets.Kind.BAR)

class QuietWidget : BlinkWidgetProvider(Widgets.Kind.QUIET)

class ToggleWidget : BlinkWidgetProvider(Widgets.Kind.TOGGLE)

class DayWidget : BlinkWidgetProvider(Widgets.Kind.DAY)
