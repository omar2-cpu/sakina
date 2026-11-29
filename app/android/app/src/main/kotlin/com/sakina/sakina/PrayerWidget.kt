package com.sakina.sakina

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * Widget الشاشة الرئيسية: الصلاة القادمة + عدّاد + مواقيت اليوم.
 * البيانات جاية من Dart: {place, items:[{n,l,t,d}]} لعدة أيام قدام، فالـ widget بيحسب الجاية بنفسه.
 */
class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) = render(ctx, mgr, ids)

    companion object {
        private val NAME_IDS = intArrayOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4)
        private val TIME_IDS = intArrayOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4)

        fun render(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
            val v = RemoteViews(ctx.packageName, R.layout.prayer_widget)
            val raw = Alarms.prefs(ctx).getString(Alarms.KEY_WIDGET, null)
            val open = PendingIntent.getActivity(ctx, 0,
                ctx.packageManager.getLaunchIntentForPackage(ctx.packageName),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            v.setOnClickPendingIntent(R.id.root, open)
            if (raw == null) {
                v.setTextViewText(R.id.next, "افتح التطبيق")
                ids.forEach { mgr.updateAppWidget(it, v) }; return
            }
            val o = JSONObject(raw)
            val items = o.getJSONArray("items")
            val now = System.currentTimeMillis()
            var next: JSONObject? = null
            for (i in 0 until items.length()) {
                val it = items.getJSONObject(i)
                if (it.getLong("t") > now) { next = it; break }
            }
            v.setTextViewText(R.id.place, o.optString("place"))
            if (next != null) {
                v.setTextViewText(R.id.next, next.getString("n"))
                v.setTextViewText(R.id.nextTime, next.getString("l"))
                val base = SystemClock.elapsedRealtime() + (next.getLong("t") - now)
                v.setChronometer(R.id.count, base, null, true)
                v.setChronometerCountDown(R.id.count, true)
                // مواقيت يوم الصلاة الجاية
                val day = next.getString("d")
                var k = 0
                for (i in 0 until items.length()) {
                    val it = items.getJSONObject(i)
                    if (it.getString("d") != day || k > 4) continue
                    v.setTextViewText(NAME_IDS[k], it.getString("n"))
                    v.setTextViewText(TIME_IDS[k], it.getString("l"))
                    k++
                }
            } else {
                v.setTextViewText(R.id.next, "افتح التطبيق لتحديث المواقيت")
            }
            ids.forEach { mgr.updateAppWidget(it, v) }
        }
    }
}
