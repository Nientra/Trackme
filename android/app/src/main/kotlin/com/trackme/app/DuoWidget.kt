package com.trackme.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar

/**
 * TrackMe's streak widget.
 *
 * Four states, one card, one character:
 *  - [State.READY]   today is not earned yet and there is still time
 *  - [State.AT_RISK] today is not earned and the day is nearly gone
 *  - [State.DONE]    today is earned, the flame is full
 *  - [State.REPAIR]  yesterday was missed, the streak is cold
 *
 * The state drives the sloth pose, the flame level, the reaction line and
 * the next-step line. The card itself never changes colour, so a glance
 * reads the character, not a colour code.
 *
 * Sizes: one layout, two faces. At 2x1 the mascot, the reaction line and
 * the week strip are hidden and the whole widget is the tap target. At 4x2
 * everything shows, including the tap-to-check-in pill.
 */
object DuoWidget {
    const val KEY_STYLE = "widget_style"
    const val KEY_BG_PATH = "widget_bg_path"
    const val KEY_USER_NAME = "user_name"

    enum class State { READY, AT_RISK, DONE, REPAIR }

    data class Model(
        val kind: String,          // "goal" or "quest"
        val id: String,            // goal/quest id ("" = nothing to check off)
        val title: String,
        val streak: Int,
        val done: Boolean,
        val themeId: String?,
        val last5: BooleanArray,   // oldest -> today
        val openUri: String,
        val yesterdayDone: Boolean = false,
    )

    fun stateFor(done: Boolean, yesterdayDone: Boolean, streak: Int, hour: Int): State = when {
        done -> State.DONE
        streak <= 0 && !yesterdayDone -> State.REPAIR
        hour >= 19 || hour < 4 -> State.AT_RISK
        else -> State.READY
    }

    private fun firstName(raw: String?): String {
        val n = (raw ?: "").trim()
        if (n.isEmpty() || n.equals("learner", true)) return ""
        return n.split(" ", ".", "_").first().replaceFirstChar { it.uppercase() }
    }

    fun messageFor(state: State, name: String): String {
        val who = if (name.isEmpty()) "" else ", $name"
        return when (state) {
            State.DONE -> "Flame kept$who!"
            State.READY -> "Ready$who?"
            State.AT_RISK -> "Flame's getting low"
            State.REPAIR -> "The fire went out"
        }
    }

    /**
     * The one line that tells the user what to do next. The 2x1 size only
     * has room for the short form, so it asks for the same thing in fewer
     * words rather than truncating the full sentence mid-word.
     */
    fun nextFor(state: State, streak: Int, hoursLeft: Int, short: Boolean = false): String {
        if (short) {
            return when (state) {
                State.DONE -> "Kept today."
                State.READY -> "Keep the flame."
                State.AT_RISK -> "${hoursLeft}h left."
                State.REPAIR -> "Light it again."
            }
        }
        return when (state) {
            State.DONE -> "$streak ${if (streak == 1) "day" else "days"} lit. Rest easy."
            State.READY -> "One quest keeps the flame."
            State.AT_RISK -> "${hoursLeft}h left. One quest keeps it."
            State.REPAIR -> "Light it again with one quest."
        }
    }

    private fun slothFor(state: State): Int = when (state) {
        State.READY -> R.drawable.widget_sloth_warm
        State.AT_RISK -> R.drawable.widget_sloth_dozing
        State.DONE -> R.drawable.widget_sloth_cheer
        State.REPAIR -> R.drawable.widget_sloth_asleep
    }

    private fun flameFor(state: State): Int = when (state) {
        State.READY -> R.drawable.widget_flame_mid
        State.AT_RISK -> R.drawable.widget_flame_low
        State.DONE -> R.drawable.widget_flame_full
        State.REPAIR -> R.drawable.widget_flame_low
    }

    private val dayLabelIds = intArrayOf(
        R.id.duo_day_0_label, R.id.duo_day_1_label, R.id.duo_day_2_label,
        R.id.duo_day_3_label, R.id.duo_day_4_label
    )
    private val dayPillIds = intArrayOf(
        R.id.duo_day_0_pill, R.id.duo_day_1_pill, R.id.duo_day_2_pill,
        R.id.duo_day_3_pill, R.id.duo_day_4_pill
    )
    private val letters = arrayOf("S", "M", "T", "W", "T", "F", "S")

    fun render(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        widgetData: SharedPreferences,
        m: Model,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.widget_duo)
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        val state = stateFor(m.done, m.yesterdayDone, m.streak, hour)
        val name = firstName(widgetData.getString(KEY_USER_NAME, null))
        val hoursLeft = if (hour >= 19) (24 - hour + 4).coerceAtMost(9) else (19 - hour).coerceAtLeast(1)

        // Optional custom photo still wins over the flat card.
        val photo = loadBackground(widgetData.getString(KEY_BG_PATH, null))
        if (photo != null) {
            views.setImageViewBitmap(R.id.duo_bg_image, photo)
            views.setViewVisibility(R.id.duo_bg_image, View.VISIBLE)
            views.setViewVisibility(R.id.duo_bg_scrim, View.VISIBLE)
        } else {
            views.setViewVisibility(R.id.duo_bg_image, View.GONE)
            views.setViewVisibility(R.id.duo_bg_scrim, View.GONE)
        }

        // Size first: the copy depends on how much room there is.
        val options = appWidgetManager.getAppWidgetOptions(appWidgetId)
        val w = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val h = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
        val medium = if (h > 0) h >= 96 else w >= 200
        val showStrip = medium && (h == 0 || h >= 110)

        views.setTextViewText(
            R.id.duo_streak,
            "${m.streak} ${if (m.streak == 1) "day" else "days"}"
        )
        views.setTextViewText(R.id.duo_message, messageFor(state, name))
        views.setTextViewText(R.id.duo_next, nextFor(state, m.streak, hoursLeft, short = !medium))
        views.setTextViewText(R.id.duo_title, m.title)
        views.setImageViewResource(R.id.duo_mascot, slothFor(state))
        views.setImageViewResource(R.id.duo_flame_img, flameFor(state))

        // 5-day strip ending today.
        val cal = Calendar.getInstance()
        val todayDow = cal.get(Calendar.DAY_OF_WEEK) - 1
        for (i in 0 until 5) {
            val dow = ((todayDow - (4 - i)) % 7 + 7) % 7
            views.setTextViewText(dayLabelIds[i], letters[dow])
            val done = m.last5.getOrElse(i) { false }
            val isToday = i == 4
            views.setInt(
                dayPillIds[i], "setBackgroundResource",
                when {
                    done -> R.drawable.bg_duo_pill_done
                    isToday -> R.drawable.bg_duo_pill_today
                    else -> R.drawable.bg_duo_pill_missed
                }
            )
            views.setTextViewText(dayPillIds[i], if (done) "✓" else "")
        }

        // 2x1 hides the character, the reaction line and the strip.
        views.setViewVisibility(R.id.duo_mascot, if (medium) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.duo_message, if (medium) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.duo_week_row, if (showStrip) View.VISIBLE else View.GONE)
        views.setTextViewTextSize(
            R.id.duo_streak, TypedValue.COMPLEX_UNIT_SP, if (medium) 20f else 16f
        )
        views.setTextViewTextSize(
            R.id.duo_next, TypedValue.COMPLEX_UNIT_SP, if (medium) 11f else 9.5f
        )
        views.setViewPadding(
            R.id.duo_content,
            dp(context, if (medium) 12 else 9), dp(context, if (medium) 10 else 7),
            dp(context, if (medium) 10 else 8), dp(context, if (medium) 10 else 7)
        )

        // Check-in pill: taps straight into today's quest without opening
        // the app's home screen. Small size has no room for it, so there the
        // whole widget taps through to the same quest.
        if (m.id.isNotEmpty() && !m.done) {
            views.setInt(R.id.duo_check, "setBackgroundResource", R.drawable.bg_streak_checkin)
            views.setTextViewText(R.id.duo_check, "✓")
            views.setOnClickPendingIntent(R.id.duo_check, checkOffIntent(context, m.kind, m.id))
            views.setViewVisibility(R.id.duo_check, if (medium) View.VISIBLE else View.GONE)
        } else if (m.done) {
            views.setInt(R.id.duo_check, "setBackgroundResource", R.drawable.bg_streak_checkin_done)
            views.setTextViewText(R.id.duo_check, "✓")
            views.setOnClickPendingIntent(R.id.duo_check, launch(context, m.openUri))
            views.setViewVisibility(R.id.duo_check, if (medium) View.VISIBLE else View.GONE)
        } else {
            views.setViewVisibility(R.id.duo_check, View.GONE)
        }

        views.setOnClickPendingIntent(R.id.duo_root, launch(context, m.openUri))
        return views
    }

    private fun dp(context: Context, value: Int): Int =
        (value * context.resources.displayMetrics.density).toInt()

    fun launch(context: Context, uri: String): PendingIntent =
        es.antonborri.home_widget.HomeWidgetLaunchIntent.getActivity(
            context, MainActivity::class.java, android.net.Uri.parse(uri)
        )

    internal fun checkOffIntent(context: Context, kind: String, id: String): PendingIntent {
        val intent = Intent(context, WidgetCheckOffReceiver::class.java).apply {
            action = WidgetCheckOffReceiver.ACTION
            putExtra(WidgetCheckOffReceiver.EXTRA_KIND, kind)
            putExtra(WidgetCheckOffReceiver.EXTRA_ID, id)
            data = android.net.Uri.parse("trackme://checkoff/$kind/${android.net.Uri.encode(id)}")
        }
        return PendingIntent.getBroadcast(
            context, "$kind:$id".hashCode(), intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** Decodes the custom photo small enough for the RemoteViews size limit. */
    private fun loadBackground(path: String?): Bitmap? {
        if (path.isNullOrEmpty()) return null
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, bounds)
            if (bounds.outWidth <= 0) return null
            var sample = 1
            while (bounds.outWidth / sample > 720 || bounds.outHeight / sample > 720) sample *= 2
            val opts = BitmapFactory.Options().apply {
                inSampleSize = sample
                inPreferredConfig = Bitmap.Config.RGB_565
            }
            BitmapFactory.decodeFile(path, opts)
        } catch (e: Exception) {
            null
        }
    }

    /** Redraws every goal and quest widget. */
    fun refreshAll(context: Context) {
        val mgr = AppWidgetManager.getInstance(context)
        val data = es.antonborri.home_widget.HomeWidgetPlugin.getData(context)
        for (id in mgr.getAppWidgetIds(ComponentName(context, TrackMeGoalWidgetProvider::class.java))) {
            TrackMeGoalWidgetProvider.updateAppWidget(context, mgr, id, data)
        }
        for (id in mgr.getAppWidgetIds(ComponentName(context, TrackMeQuestWidgetProvider::class.java))) {
            TrackMeQuestWidgetProvider.updateQuestWidget(context, mgr, id, data)
        }
    }

    fun last5From(arr: org.json.JSONArray?): BooleanArray =
        BooleanArray(5) { i -> arr?.optBoolean(i, false) ?: false }
}
