package com.example.mynewapp.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews
import com.example.mynewapp.MainActivity
import com.example.mynewapp.R

/**
 * Home-screen widget: today's wird of the active khatma, from the snapshot the app wrote when it was
 * last left. It redraws itself after midnight, when a new wird begins. Tapping it opens Home, where
 * the khatma's card is.
 */
class KhatmaWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) = render(context)

    override fun onAppWidgetOptionsChanged(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        options: Bundle,
    ) = render(context)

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

    override fun onDisabled(context: Context) = schedule(context, null)

    companion object {
        private const val ACTION_REFRESH = "com.hadeeths.widget.KHATMA_REFRESH"
        private const val PREFS = "hadeeths_widget"
        private const val KEY = "khatma"

        /** Stores what the app sent (null forgets it) and redraws every widget. */
        fun save(context: Context, snapshot: String?) {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            if (snapshot == null) prefs.remove(KEY) else prefs.putString(KEY, snapshot)
            prefs.apply()
            render(context)
        }

        private fun render(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, KhatmaWidget::class.java))
            val text = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY, null)
            val now = System.currentTimeMillis()
            val khatma = KhatmaSnapshot.parse(text)
            if (ids.isEmpty() || khatma == null) {
                schedule(context, null)
                return
            }
            val painter = KhatmaPainter(context)
            for (id in ids) {
                val options = manager.getAppWidgetOptions(id)
                val w = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
                val h = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
                manager.updateAppWidget(
                    id,
                    views(
                        context, painter, khatma, khatma.dayAt(now),
                        (if (w > 0) w else 170).toFloat(), (if (h > 0) h else 170).toFloat(),
                    ),
                )
            }
            schedule(context, khatma.nextChange(now))
        }

        internal fun views(
            context: Context,
            painter: KhatmaPainter,
            khatma: KhatmaSnapshot,
            day: KhatmaDay,
            w: Float,
            h: Float,
        ): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_khatma)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                // Both looks, so it follows the phone's theme without being redrawn.
                views.setIcon(
                    R.id.widget_khatma,
                    "setImageIcon",
                    Icon.createWithBitmap(painter.paint(khatma, day, false, w, h)),
                    Icon.createWithBitmap(painter.paint(khatma, day, true, w, h)),
                )
            } else {
                val mode = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                val dark = mode == Configuration.UI_MODE_NIGHT_YES
                views.setImageViewBitmap(R.id.widget_khatma, painter.paint(khatma, day, dark, w, h))
            }
            views.setContentDescription(R.id.widget_khatma, "${day.title}\n${day.line}")
            val open = Intent(context, MainActivity::class.java)
                .putExtra(MainActivity.EXTRA_ROUTE, MainActivity.ROUTE_KHATMA)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            views.setOnClickPendingIntent(
                R.id.widget_khatma,
                PendingIntent.getActivity(
                    context, 2, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
            return views
        }

        /** Redraw soon after [atMillis]; null cancels. A few minutes after midnight are no harm. */
        private fun schedule(context: Context, atMillis: Long?) {
            val alarms = context.getSystemService(AlarmManager::class.java) ?: return
            val refresh = PendingIntent.getBroadcast(
                context,
                3,
                Intent(context, KhatmaWidget::class.java).setAction(ACTION_REFRESH),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            alarms.cancel(refresh)
            if (atMillis != null) alarms.setWindow(AlarmManager.RTC, atMillis + 1_000, SkySchedule.WINDOW, refresh)
        }
    }
}
