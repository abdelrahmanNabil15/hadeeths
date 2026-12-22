package com.example.mynewapp.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import com.example.mynewapp.MainActivity
import com.example.mynewapp.R

/**
 * Home-screen widget: the next prayer time and the one after it, from the snapshot the app wrote.
 * It never runs Dart and needs no permission. It redraws itself at each prayer time (exactly when
 * the user allowed exact alarms for reminders, otherwise when the system lets it), after a restart
 * and after a change of clock or time zone. Tapping it opens the app's Prayer section.
 *
 * It is drawn as the sky of the hour, see [Sky] and [SkyPainter]; the plain card is what is left when
 * the snapshot has no period for now.
 */
class NextPrayerWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        render(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        when (intent.action) {
            ACTION_REFRESH,
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> render(context)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) {
        render(context)
    }

    override fun onDisabled(context: Context) {
        schedule(context, null)
    }

    companion object {
        const val ACTION_REFRESH = "com.hadeeths.widget.REFRESH"
        private const val PREFS = "hadeeths_widget"
        private const val KEY = "snapshot"
        private const val KEY_SKY = "offers_sky"
        private const val SKY_INFO = "com.hadeeths.widget.SKY_INFO"

        /** Stores what the app sent (null forgets it) and redraws every widget. */
        fun save(context: Context, snapshot: String?) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            if (snapshot == null) prefs.remove(KEY) else prefs.putString(KEY, snapshot)
            prefs.apply()
            offer(context, WidgetSnapshot.parse(snapshot)?.sky != null)
            render(context, snapshot)
        }

        fun render(context: Context, snapshotText: String? = null) {
            val text = snapshotText
                ?: context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
            val snapshot = WidgetSnapshot.parse(text)
            val now = System.currentTimeMillis()
            val content = NextPrayerSelector.select(snapshot, now)
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, NextPrayerWidget::class.java))
            if (ids.isEmpty()) {
                schedule(context, null)
                return
            }
            val nextPrayer = (content as? WidgetContent.Next)?.refreshAtMillis
            val sky = snapshot?.sky
            val period = sky?.periodAt(now)
            if (sky == null || period == null) {
                manager.updateAppWidget(ids, views(context, content))
                val at = listOfNotNull(nextPrayer, sky?.nextStart(now)).minOrNull()
                schedule(context, at)
                return
            }
            val exact = canBeExact(context)
            val painter = SkyPainter(context)
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                // Upright: the narrower width with the taller height.
                val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
                manager.updateAppWidget(
                    id,
                    skyViews(
                        context, painter, sky, period, snapshot, content, now, exact,
                        (if (w > 0) w else 340).toFloat(), (if (h > 0) h else 170).toFloat(),
                    ),
                )
            }
            var redraw = SkySchedule.next(period, nextPrayer, now, exact)
            // Ramadan and Eid can begin between two prayers.
            val start = if (period.kind == SkyKind.PRAYER) sky.nextStart(now) else null
            if (start != null && start < redraw.atMillis) redraw = Redraw(start, true)
            schedule(context, redraw.atMillis, onTheDot = redraw.onTheDot)
        }

        /** The sky with its words, and the countdown running over it. Sizes in dp. */
        internal fun skyViews(
            context: Context,
            painter: SkyPainter,
            sky: Sky,
            period: SkyPeriod,
            snapshot: WidgetSnapshot,
            content: WidgetContent,
            now: Long,
            exact: Boolean,
            w: Float,
            h: Float,
        ): RemoteViews {
            val next = (content as? WidgetContent.Next)?.next
            val then = (content as? WidgetContent.Next)?.then
                ?.let { "${snapshot.thenLabel} ${it.name} ${latinDigits(it.time)}" }.orEmpty()
            val ordinary = period.kind == SkyKind.PRAYER
            val footer = period.footer.ifEmpty { next?.let { "${it.name} ${latinDigits(it.time)}" }.orEmpty() }
            val counting = SkySchedule.showsCountdown(period, now, exact)
            val words = when {
                // One row high there is no footer, so the name comes with its time.
                ordinary && counting ->
                    SkyWords(if (h < 110) period.caption else period.heading, null, footer, then)
                ordinary -> SkyWords("", period.caption, "", then)
                counting -> SkyWords(period.heading, null, footer, period.caption)
                period.countsDown -> SkyWords("", footer, "", period.caption)
                else -> SkyWords(period.heading, period.main, footer, period.caption)
            }
            val prayers = if (ordinary) prayersOf(snapshot, sky, period.toMillis) else emptyList()
            val views = RemoteViews(context.packageName, R.layout.widget_next_prayer)
            views.setViewVisibility(R.id.widget_plain, View.GONE)
            views.setViewVisibility(R.id.widget_sky, View.VISIBLE)
            views.setImageViewBitmap(R.id.widget_sky, painter.paint(sky, period, words, prayers, now, w, h))
            views.setContentDescription(
                R.id.widget_sky,
                (if (ordinary) listOf(period.caption, then)
                else listOf(words.caption, words.heading, words.main.orEmpty(), words.footer))
                    .filter { it.isNotEmpty() }
                    .joinToString("\n"),
            )
            views.setViewVisibility(R.id.widget_count, if (counting) View.VISIBLE else View.GONE)
            if (counting) {
                views.setTextViewTextSize(
                    R.id.widget_count, TypedValue.COMPLEX_UNIT_DIP, SkyPainter.countSize(w, h),
                )
                views.setChronometerCountDown(R.id.widget_count, true)
                views.setChronometer(
                    R.id.widget_count,
                    SystemClock.elapsedRealtime() + period.toMillis - now,
                    null,
                    true,
                )
            }
            views.setOnClickPendingIntent(R.id.widget_root, openPrayer(context))
            return views
        }

        /** The five prayers under the ordinary sky, with [nextMillis] as the coming one. */
        private fun prayersOf(snapshot: WidgetSnapshot, sky: Sky, nextMillis: Long): List<SkyPrayer> =
            sky.prayersOfDay(nextMillis).mapNotNull { at ->
                snapshot.times.firstOrNull { it.atMillis == at }?.let {
                    SkyPrayer(it.name, clockOnly(latinDigits(it.time)), at < nextMillis, at == nextMillis)
                }
            }

        /** Offers the widget at the size of the sky, or at its ordinary one. */
        private fun offer(context: Context, sky: Boolean) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            if (prefs.getBoolean(KEY_SKY, false) == sky) return
            AppWidgetManager.getInstance(context).updateAppWidgetProviderInfo(
                ComponentName(context, NextPrayerWidget::class.java),
                if (sky) SKY_INFO else null,
            )
            prefs.edit().putBoolean(KEY_SKY, sky).apply()
        }

        private fun views(context: Context, content: WidgetContent): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_next_prayer)
            views.setViewVisibility(R.id.widget_plain, View.VISIBLE)
            views.setViewVisibility(R.id.widget_sky, View.GONE)
            views.setViewVisibility(R.id.widget_count, View.GONE)
            when (content) {
                is WidgetContent.Next -> {
                    views.setViewVisibility(R.id.widget_message, View.GONE)
                    views.setViewVisibility(R.id.widget_heading, View.VISIBLE)
                    views.setViewVisibility(R.id.widget_next, View.VISIBLE)
                    views.setTextViewText(R.id.widget_heading, content.heading)
                    // Name and time in one text, so the reading order follows the language.
                    views.setTextViewText(
                        R.id.widget_next,
                        "${content.next.name}  ${content.next.time}",
                    )
                    val then = content.then
                    if (then == null) {
                        views.setViewVisibility(R.id.widget_then, View.GONE)
                    } else {
                        views.setViewVisibility(R.id.widget_then, View.VISIBLE)
                        views.setTextViewText(
                            R.id.widget_then,
                            "${content.thenLabel} ${then.name}  ${then.time}",
                        )
                    }
                }
                WidgetContent.OpenApp -> {
                    views.setViewVisibility(R.id.widget_heading, View.GONE)
                    views.setViewVisibility(R.id.widget_next, View.GONE)
                    views.setViewVisibility(R.id.widget_then, View.GONE)
                    views.setViewVisibility(R.id.widget_message, View.VISIBLE)
                }
            }
            views.setOnClickPendingIntent(R.id.widget_root, openPrayer(context))
            return views
        }

        private fun openPrayer(context: Context): PendingIntent {
            val intent = Intent(context, MainActivity::class.java)
                .putExtra(MainActivity.EXTRA_ROUTE, MainActivity.ROUTE_PRAYER)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            return PendingIntent.getActivity(
                context,
                0,
                intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

        private fun canBeExact(context: Context) =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                context.getSystemService(AlarmManager::class.java)?.canScheduleExactAlarms() == true

        /** Redraw just after [atMillis]; null cancels. Exactly then only if it must be [onTheDot]. */
        private fun schedule(context: Context, atMillis: Long?, onTheDot: Boolean = true) {
            val alarms = context.getSystemService(AlarmManager::class.java) ?: return
            val refresh = PendingIntent.getBroadcast(
                context,
                1,
                Intent(context, NextPrayerWidget::class.java).setAction(ACTION_REFRESH),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            alarms.cancel(refresh)
            if (atMillis == null) return
            val at = atMillis + 1_000
            val exact = onTheDot && canBeExact(context)
            try {
                if (exact) {
                    alarms.setExactAndAllowWhileIdle(AlarmManager.RTC, at, refresh)
                } else {
                    window(alarms, at, refresh)
                }
            } catch (_: SecurityException) {
                window(alarms, at, refresh)
            }
        }

        /**
         * Without exact alarms: within ten minutes of the time (the shortest window the system grants)
         * rather than "some time in the next hour". Not an allow-while-idle alarm: the widget is only seen
         * with the screen on, which ends idle, and due alarms are then delivered.
         */
        private fun window(alarms: AlarmManager, at: Long, refresh: PendingIntent) {
            alarms.setWindow(AlarmManager.RTC, at, WINDOW_MILLIS, refresh)
        }

        private const val WINDOW_MILLIS = 10 * 60 * 1_000L
    }
}
