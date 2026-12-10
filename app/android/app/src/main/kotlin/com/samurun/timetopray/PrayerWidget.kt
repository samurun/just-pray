package com.samurun.timetopray

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.SystemClock
import android.text.format.DateFormat
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import java.util.Date

/**
 * Home-screen widget: the next prayer with a countdown, and on wider widgets the day's times.
 * The app hands over [WidgetStore.DAYS] days of times, worked out in Dart, each time it opens,
 * so the widget needs no location or internet of its own.
 */
class PrayerWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        ids.forEach { render(context, manager, it) }
        scheduleNext(context)
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) {
        render(context, manager, id)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            Intent.ACTION_TIME_CHANGED, Intent.ACTION_TIMEZONE_CHANGED, Intent.ACTION_DATE_CHANGED -> updateAll(context)
        }
    }

    companion object {
        /** Sunrise isn't a prayer, so it's never "next", as in the iOS widget. */
        private val prayers = listOf(0, 2, 3, 4, 5)
        private val names = listOf(R.string.fajr, R.string.sunrise, R.string.dhuhr, R.string.asr, R.string.maghrib, R.string.isha)
        private val row = listOf(R.id.row0, 0, R.id.row2, R.id.row3, R.id.row4, R.id.row5)
        private val rowName = listOf(R.id.name0, 0, R.id.name2, R.id.name3, R.id.name4, R.id.name5)
        private val rowTime = listOf(R.id.time0, 0, R.id.time2, R.id.time3, R.id.time4, R.id.time5)

        /** Redraws every Time to Pray widget, after the app saved new times or the clock changed. */
        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, PrayerWidget::class.java))
            ids.forEach { render(context, manager, it) }
            scheduleNext(context)
        }

        /** The day holding the next prayer after [now], and that prayer's index. */
        private fun next(days: List<LongArray>, now: Long): Pair<LongArray, Int>? {
            for (day in days) for (i in prayers) if (day[i] > now) return day to i
            return null
        }

        private fun render(context: Context, manager: AppWidgetManager, id: Int) {
            val wide = manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) >= 220
            val views = RemoteViews(context.packageName, if (wide) R.layout.widget_wide else R.layout.widget_small)
            views.setOnClickPendingIntent(R.id.root, openApp(context))
            // Text from the layout file is filled in by the launcher in its own language, which
            // can differ from the app's (per-app language), so every label is set from here.
            views.setTextViewText(R.id.empty, context.getString(R.string.open_app))

            val now = System.currentTimeMillis()
            val found = next(WidgetStore.days(context), now)
            if (found == null) {
                // No location yet, or the saved days ran out: the app refreshes them when opened.
                views.setViewVisibility(R.id.content, View.GONE)
                views.setViewVisibility(R.id.empty, View.VISIBLE)
                manager.updateAppWidget(id, views)
                return
            }
            val (day, i) = found
            val fmt = timeFormat(context)
            views.setViewVisibility(R.id.content, View.VISIBLE)
            views.setViewVisibility(R.id.empty, View.GONE)
            val soft = R.color.widget_soft
            WidgetText.set(context, views, R.id.next_name, context.getString(names[i]), 20f, WidgetText.HEAVY, soft)
            WidgetText.set(context, views, R.id.next_time, fmt.format(Date(day[i])), 46f, WidgetText.HEAVY, R.color.widget_accent)
            WidgetText.set(context, views, R.id.in_label, context.getString(R.string.in_time), 14f, WidgetText.REGULAR, soft)
            // Counts down on its own; the alarm in scheduleNext moves on to the next prayer.
            views.setChronometer(R.id.countdown, SystemClock.elapsedRealtime() + (day[i] - now), null, true)
            views.setChronometerCountDown(R.id.countdown, true)
            views.setContentDescription(R.id.root, context.getString(R.string.next_prayer_is, context.getString(names[i])))
            if (wide) {
                for (p in prayers) {
                    val font = if (p == i) WidgetText.BOLD else WidgetText.REGULAR
                    val color = if (p == i) R.color.widget_ink else soft
                    WidgetText.set(context, views, rowName[p], context.getString(names[p]), 15f, font, color)
                    // no AM or PM: the prayer's name says which, and there isn't room for both
                    val clock = fmt.format(Date(day[p])).filter { it.isDigit() || it == ':' }
                    WidgetText.set(context, views, rowTime[p], clock, 15f, WidgetText.BOLD, color)
                    views.setInt(row[p], "setBackgroundResource", if (p == i) R.drawable.widget_row else 0)
                }
            }
            manager.updateAppWidget(id, views)
        }

        /** Hours and minutes in the phone's 12/24-hour setting; plain 17:50 as in the app (Thai's own pattern adds "น."). */
        private fun timeFormat(context: Context): java.text.DateFormat {
            val locale = context.resources.configuration.locales[0]
            val pattern = if (DateFormat.is24HourFormat(context)) "HH:mm" else DateFormat.getBestDateTimePattern(locale, "hm")
            return java.text.SimpleDateFormat(pattern, locale)
        }

        private fun openApp(context: Context): PendingIntent =
            PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )

        /** Wakes the widget when the next prayer starts, so it moves on to the one after. */
        private fun scheduleNext(context: Context) {
            val alarm = context.getSystemService(AlarmManager::class.java) ?: return
            val intent = Intent(context, PrayerWidget::class.java).setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(
                    AppWidgetManager.EXTRA_APPWIDGET_IDS,
                    AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, PrayerWidget::class.java)),
                )
            val pending = PendingIntent.getBroadcast(
                context, 1, intent, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            val at = next(WidgetStore.days(context), System.currentTimeMillis())?.let { (day, i) -> day[i] + 1000 }
            if (at == null) alarm.cancel(pending) else alarm.set(AlarmManager.RTC, at, pending)
        }
    }
}

/** The days of times the app saved for the widget, in the widget's own preferences file. */
object WidgetStore {
    const val DAYS = "days"
    private const val FILE = "prayer_widget"

    fun save(context: Context, days: List<List<Long>>) {
        val json = JSONArray(days.map { JSONArray(it) }).toString()
        context.getSharedPreferences(FILE, Context.MODE_PRIVATE).edit().putString(DAYS, json).apply()
    }

    fun days(context: Context): List<LongArray> {
        val raw = context.getSharedPreferences(FILE, Context.MODE_PRIVATE).getString(DAYS, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).map { d ->
                val day = arr.getJSONArray(d)
                LongArray(day.length()) { day.getLong(it) }
            }.filter { it.size == 6 }
        } catch (e: org.json.JSONException) {
            emptyList()
        }
    }
}
