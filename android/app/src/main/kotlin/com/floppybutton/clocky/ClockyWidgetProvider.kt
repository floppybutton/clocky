package com.floppybutton.clocky

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class ClockyWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.clocky_widget_layout).apply {
                val statusLabel = widgetData.getString("status_label", "Off the Clock")
                val todayLabel = widgetData.getString("today_label", "0h 00m / 8h 00m")
                val weekRemaining = widgetData.getString("week_remaining_label", "40h 00m left")
                val actionLabel = widgetData.getString("action_label", "Clock In")
                val dailyPct = widgetData.getInt("daily_pct", 0)
                val weeklyPct = widgetData.getInt("weekly_pct", 0)

                setTextViewText(R.id.widget_status, statusLabel)
                setTextViewText(R.id.widget_today, "Today: $todayLabel ($dailyPct%)")
                setTextViewText(R.id.widget_week_remaining, "Week: $weekRemaining ($weeklyPct%)")
                setTextViewText(R.id.widget_action_button, actionLabel)

                // Tap card opens app
                val openIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("clocky://open"),
                )
                setOnClickPendingIntent(R.id.widget_root, openIntent)

                // Tap action pill triggers quick Clock In / Clock Out
                val toggleIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("clocky://toggle_clock"),
                )
                setOnClickPendingIntent(R.id.widget_action_button, toggleIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
