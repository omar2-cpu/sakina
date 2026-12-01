package com.sakina.sakina

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * الـ Widgets (٣ أحجام) + الإشعار الثابت بالعدّاد.
 * البيانات جاية من Dart: {place, hijri, done:[keys اللي اتصلّت النهاردة], items:[{k,n,l,t,d}]}
 * لعدة أيام قدام، فكل حاجة بتحسب "الصلاة الجاية" بنفسها حتى والتطبيق مقفول.
 */
object PrayerViews {
    private val NAME = intArrayOf(R.id.n0, R.id.n1, R.id.n2, R.id.n3, R.id.n4)
    private val TIME = intArrayOf(R.id.t0, R.id.t1, R.id.t2, R.id.t3, R.id.t4)
    private val ROW = intArrayOf(R.id.r0, R.id.r1, R.id.r2, R.id.r3, R.id.r4)

    fun icon(k: String) = when (k) {
        "fajr" -> R.drawable.wi_fajr
        "sunrise" -> R.drawable.wi_sunrise
        "dhuhr" -> R.drawable.wi_dhuhr
        "asr" -> R.drawable.wi_asr
        "maghrib" -> R.drawable.wi_maghrib
        else -> R.drawable.wi_isha
    }

    data class State(val o: JSONObject, val next: JSONObject?, val dayItems: List<JSONObject>)

    fun state(ctx: Context): State? {
        val raw = Alarms.prefs(ctx).getString(Alarms.KEY_WIDGET, null) ?: return null
        val o = JSONObject(raw)
        val items = o.getJSONArray("items")
        val now = System.currentTimeMillis()
        var next: JSONObject? = null
        for (i in 0 until items.length()) {
            val it = items.getJSONObject(i)
            if (it.getLong("t") > now) { next = it; break }
        }
        val day = next?.getString("d")
        val dayItems = (0 until items.length()).map { items.getJSONObject(it) }.filter { it.getString("d") == day }
        return State(o, next, dayItems)
    }

    private fun openApp(ctx: Context) = PendingIntent.getActivity(ctx, 0,
        ctx.packageManager.getLaunchIntentForPackage(ctx.packageName),
        PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)

    /** يملأ أي layout فيه نفس الـ ids */
    fun fill(ctx: Context, layout: Int, withRows: Boolean, withDone: Boolean): RemoteViews {
        val v = RemoteViews(ctx.packageName, layout)
        val isNotif = layout == R.layout.notif_next
        if (!isNotif) v.setOnClickPendingIntent(R.id.root, openApp(ctx))
        val s = state(ctx)
        if (s?.next == null) {
            v.setTextViewText(R.id.next, if (ctx.resources.configuration.locales[0].language == "ar") "افتح سكينة" else "Open Sakina")
            return v
        }
        val next = s.next
        val now = System.currentTimeMillis()
        v.setTextViewText(R.id.next, next.getString("n"))
        v.setTextViewText(R.id.nextTime, next.getString("l"))
        v.setImageViewResource(R.id.nextIcon, icon(next.optString("k")))
        v.setChronometer(R.id.count, SystemClock.elapsedRealtime() + (next.getLong("t") - now), null, true)
        v.setChronometerCountDown(R.id.count, true)
        if (!isNotif) v.setTextViewText(R.id.place, s.o.optString("place"))
        if (layout == R.layout.widget_large) v.setTextViewText(R.id.hijri, s.o.optString("hijri"))
        if (withRows) {
            val done = s.o.optJSONArray("done")
            val doneSet = (0 until (done?.length() ?: 0)).map { done!!.getString(it) }.toSet()
            for (i in 0 until minOf(5, s.dayItems.size)) {
                val it = s.dayItems[i]
                val isNext = it.getLong("t") == next.getLong("t")
                v.setTextViewText(NAME[i], it.getString("n"))
                v.setTextViewText(TIME[i], it.getString("l"))
                v.setInt(ROW[i], "setBackgroundResource", if (isNext) R.drawable.widget_row_now else 0)
                if (withDone) {
                    v.setImageViewResource(ICON[i], icon(it.optString("k")))
                    v.setTextViewText(DONE[i], if (doneSet.contains(it.optString("k")) && it.getString("d") == s.o.optString("today")) "✓" else "")
                }
            }
        }
        return v
    }

    private val ICON = intArrayOf(R.id.i0, R.id.i1, R.id.i2, R.id.i3, R.id.i4)
    private val DONE = intArrayOf(R.id.d0, R.id.d1, R.id.d2, R.id.d3, R.id.d4)

    fun updateAll(ctx: Context) {
        val mgr = AppWidgetManager.getInstance(ctx)
        fun upd(cls: Class<*>, layout: Int, rows: Boolean, done: Boolean) {
            val ids = mgr.getAppWidgetIds(ComponentName(ctx, cls))
            if (ids.isNotEmpty()) mgr.updateAppWidget(ids, fill(ctx, layout, rows, done))
        }
        upd(PrayerWidgetSmall::class.java, R.layout.widget_small, false, false)
        upd(PrayerWidget::class.java, R.layout.prayer_widget, true, false)
        upd(PrayerWidgetLarge::class.java, R.layout.widget_large, true, true)
        NextPrayerNotif.update(ctx)
    }
}

class PrayerWidgetSmall : AppWidgetProvider() {
    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) = PrayerViews.updateAll(ctx)
}

class PrayerWidget : AppWidgetProvider() {
    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) = PrayerViews.updateAll(ctx)
}

class PrayerWidgetLarge : AppWidgetProvider() {
    override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) = PrayerViews.updateAll(ctx)
}

/** إشعار ثابت فيه الصلاة الجاية ووقتها وعدّاد تنازلي (اختياري) */
object NextPrayerNotif {
    private const val CHANNEL = "next_prayer"
    private const val ID = 7100
    const val KEY = "countdown_notif"

    fun enabled(ctx: Context) = Alarms.prefs(ctx).getBoolean(KEY, true)

    fun update(ctx: Context) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (!enabled(ctx)) { nm.cancel(ID); return }
        val s = PrayerViews.state(ctx)
        android.util.Log.i("Sakina", "nextNotif state=${s != null} next=${s?.next}")
        if (s?.next == null) return
        val next = s.next
        if (Build.VERSION.SDK_INT >= 26 && nm.getNotificationChannel(CHANNEL) == null) {
            val ar = ctx.resources.configuration.locales[0].language == "ar"
            nm.createNotificationChannel(NotificationChannel(CHANNEL, if (ar) "الصلاة القادمة" else "Next prayer", NotificationManager.IMPORTANCE_LOW).apply {
                setShowBadge(false); setSound(null, null); enableVibration(false)
            })
        }
        val open = PendingIntent.getActivity(ctx, 3, ctx.packageManager.getLaunchIntentForPackage(ctx.packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        val ar = s.o.optString("lang", "ar") == "ar"
        val big = android.graphics.BitmapFactory.decodeResource(ctx.resources, PrayerViews.icon(next.optString("k")))
        val b = (if (Build.VERSION.SDK_INT >= 26) Notification.Builder(ctx, CHANNEL) else Notification.Builder(ctx))
            .setSmallIcon(R.drawable.ic_stat_mosque)
            .setLargeIcon(big)
            .setContentTitle("${next.getString("n")}  ${next.getString("l")}")
            .setContentText(if (ar) "الوقت المتبقي على الصلاة" else "Time left until prayer")
            .setCustomContentView(PrayerViews.fill(ctx, R.layout.notif_next, false, false))
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setSubText(s.o.optString("place"))
            .setWhen(next.getLong("t"))
            .setShowWhen(true)
            .setUsesChronometer(true)
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_STATUS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setColor(0xFF15804C.toInt())
        if (Build.VERSION.SDK_INT >= 24) b.setChronometerCountDown(true)
        try { nm.notify(ID, b.build()); android.util.Log.i("Sakina", "nextNotif posted") } catch (e: Exception) { android.util.Log.e("Sakina", "nextNotif failed", e) }
    }
}
