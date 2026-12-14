package com.imanminimal.azan_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class AzanHomeWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.azan_home_widget)

            val isTransparent = widgetData.getBoolean("is_transparent", false)
            val headerHex = if (isTransparent) {
                widgetData.getString("effective_header_argb_hex", "#CC0F4C3A")
            } else {
                widgetData.getString("header_color_hex", "#FF0F4C3A")
            }
            val bodyHex = if (isTransparent) {
                widgetData.getString("effective_body_argb_hex", "#99FFFFFF")
            } else {
                widgetData.getString("body_color_hex", "#FFFFFFFF")
            }
            val headerFgHex = widgetData.getString("header_fg_hex", "#FFFFFFFF")
            val bodyFgHex = widgetData.getString("body_fg_hex", "#FF18221E")
            val accentHex = widgetData.getString("accent_color_hex", "#FF0F4C3A")

            val headerColor = parseSafeColor(headerHex, Color.parseColor("#FF0F4C3A"))
            val bodyColor = parseSafeColor(bodyHex, Color.parseColor("#FFFFFFFF"))
            val headerFgColor = parseSafeColor(headerFgHex, Color.WHITE)
            val bodyFgColor = parseSafeColor(bodyFgHex, Color.parseColor("#FF18221E"))
            val accentColor = parseSafeColor(accentHex, Color.parseColor("#FF0F4C3A"))

            views.setInt(R.id.widget_header_container, "setBackgroundColor", headerColor)
            views.setInt(R.id.widget_body_container, "setBackgroundColor", bodyColor)

            val locationLabel = widgetData.getString("location_label", "Kuala Lumpur") ?: "Kuala Lumpur"
            val hijriDate = widgetData.getString("hijri_date", "Hijri Date") ?: "Hijri Date"
            val nextPrayerName = widgetData.getString("next_prayer_name", "Dhuhr") ?: "Dhuhr"
            val nextPrayerTime = widgetData.getString("next_prayer_time", "13:14") ?: "13:14"

            views.setTextViewText(R.id.widget_location, locationLabel)
            views.setTextViewText(R.id.widget_hijri, hijriDate)
            views.setTextViewText(R.id.widget_next_label, "Next: $nextPrayerName")
            views.setTextViewText(R.id.widget_next_time, nextPrayerTime)

            views.setTextColor(R.id.widget_location, headerFgColor)
            views.setTextColor(R.id.widget_hijri, headerFgColor)
            views.setTextColor(R.id.widget_next_label, headerFgColor)
            views.setTextColor(R.id.widget_next_time, headerFgColor)

            views.setTextViewText(R.id.widget_fajr_time, widgetData.getString("fajr_time", "--:--"))
            views.setTextViewText(R.id.widget_dhuhr_time, widgetData.getString("dhuhr_time", "--:--"))
            views.setTextViewText(R.id.widget_asr_time, widgetData.getString("asr_time", "--:--"))
            views.setTextViewText(R.id.widget_maghrib_time, widgetData.getString("maghrib_time", "--:--"))
            views.setTextViewText(R.id.widget_isha_time, widgetData.getString("isha_time", "--:--"))

            val labelIds = intArrayOf(
                R.id.widget_fajr_label,
                R.id.widget_dhuhr_label,
                R.id.widget_asr_label,
                R.id.widget_maghrib_label,
                R.id.widget_isha_label
            )
            val timeIds = intArrayOf(
                R.id.widget_fajr_time,
                R.id.widget_dhuhr_time,
                R.id.widget_asr_time,
                R.id.widget_maghrib_time,
                R.id.widget_isha_time
            )
            val names = arrayOf("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha")

            for (i in names.indices) {
                val isNext = names[i].equals(nextPrayerName, ignoreCase = true)
                views.setTextColor(labelIds[i], if (isNext) accentColor else bodyFgColor)
                views.setTextColor(timeIds[i], if (isNext) accentColor else bodyFgColor)
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launchIntent != null) {
                val pendingIntent = PendingIntent.getActivity(
                    context,
                    0,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private fun parseSafeColor(hex: String?, fallback: Int): Int {
        if (hex.isNullOrBlank()) return fallback
        return try {
            Color.parseColor(hex)
        } catch (_: IllegalArgumentException) {
            fallback
        }
    }
}
