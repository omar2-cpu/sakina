package com.sakina.sakina

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

/**
 * جدولة الأذان ووضع الصامت بمنبّهات النظام (AlarmManager) عشان تشتغل والتطبيق مقفول.
 * Dart بيبعت قائمة JSON: {id, at(ms), kind: adhan|silent_on|silent_off, title, body, sound, respectSilent}
 */
object Alarms {
    const val PREFS = "sakina_native"
    private const val KEY_ALARMS = "alarms"
    private const val KEY_IDS = "alarm_ids"
    const val KEY_WIDGET = "widget"
    const val KEY_PREV_RINGER = "prev_ringer"

    fun prefs(ctx: Context) = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    fun canExact(ctx: Context): Boolean {
        val am = ctx.getSystemService(AlarmManager::class.java)
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
    }

    fun schedule(ctx: Context, json: String) {
        cancelAll(ctx)
        prefs(ctx).edit().putString(KEY_ALARMS, json).apply()
        register(ctx, JSONArray(json))
    }

    /** يعيد تسجيل المنبهات المحفوظة (بعد إعادة تشغيل الموبايل أو تغيير الوقت) */
    fun restore(ctx: Context) {
        val json = prefs(ctx).getString(KEY_ALARMS, null) ?: return
        register(ctx, JSONArray(json))
    }

    private fun register(ctx: Context, arr: JSONArray) {
        val am = ctx.getSystemService(AlarmManager::class.java)
        val now = System.currentTimeMillis()
        val ids = JSONArray()
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            val at = o.getLong("at")
            if (at <= now) continue
            val id = o.getInt("id")
            ids.put(id)
            val pi = pending(ctx, id, o)
            if (canExact(ctx)) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
        prefs(ctx).edit().putString(KEY_IDS, ids.toString()).apply()
    }

    private fun pending(ctx: Context, id: Int, o: JSONObject?): PendingIntent {
        val intent = Intent(ctx, AlarmReceiver::class.java).apply {
            action = "com.sakina.ALARM.$id"
            if (o != null) putExtra("payload", o.toString())
        }
        return PendingIntent.getBroadcast(ctx, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    /** منبّه واحد إضافي من غير ما نلمس الباقي (لاختبار الأذان) */
    fun scheduleOne(ctx: Context, o: JSONObject) {
        val am = ctx.getSystemService(AlarmManager::class.java)
        val pi = pending(ctx, o.getInt("id"), o)
        if (canExact(ctx)) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, o.getLong("at"), pi)
        else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, o.getLong("at"), pi)
    }

    /** أقرب أذان متسجّل (للتشخيص) */
    fun nextAdhan(ctx: Context): JSONObject? {
        val arr = JSONArray(prefs(ctx).getString(KEY_ALARMS, "[]"))
        val now = System.currentTimeMillis()
        var best: JSONObject? = null
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            if (o.optString("kind") != "adhan" || o.getLong("at") <= now) continue
            if (best == null || o.getLong("at") < best.getLong("at")) best = o
        }
        return best
    }

    fun adhanCount(ctx: Context): Int {
        val arr = JSONArray(prefs(ctx).getString(KEY_ALARMS, "[]"))
        val now = System.currentTimeMillis()
        return (0 until arr.length()).count { arr.getJSONObject(it).let { o -> o.optString("kind") == "adhan" && o.getLong("at") > now } }
    }

    fun cancelAll(ctx: Context) {
        val am = ctx.getSystemService(AlarmManager::class.java)
        val ids = JSONArray(prefs(ctx).getString(KEY_IDS, "[]"))
        for (i in 0 until ids.length()) am.cancel(pending(ctx, ids.getInt(i), null))
    }

    fun hasDndAccess(ctx: Context) =
        ctx.getSystemService(NotificationManager::class.java).isNotificationPolicyAccessGranted

    fun updateWidgets(ctx: Context) {
        val mgr = AppWidgetManager.getInstance(ctx)
        val ids = mgr.getAppWidgetIds(ComponentName(ctx, PrayerWidget::class.java))
        if (ids.isNotEmpty()) PrayerWidget.render(ctx, mgr, ids)
    }
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        val o = JSONObject(intent.getStringExtra("payload") ?: return)
        Alarms.updateWidgets(ctx)
        when (o.optString("kind")) {
            "adhan" -> AdhanService.start(ctx, o)
            "silent_on" -> setSilent(ctx, true)
            "silent_off" -> setSilent(ctx, false)
        }
    }

    private fun setSilent(ctx: Context, on: Boolean) {
        if (!Alarms.hasDndAccess(ctx)) return
        val audio = ctx.getSystemService(AudioManager::class.java)
        val p = Alarms.prefs(ctx)
        try {
            if (on) {
                if (audio.ringerMode == AudioManager.RINGER_MODE_SILENT) return
                p.edit().putInt(Alarms.KEY_PREV_RINGER, audio.ringerMode).apply()
                audio.ringerMode = AudioManager.RINGER_MODE_SILENT
            } else {
                val prev = p.getInt(Alarms.KEY_PREV_RINGER, -1)
                if (prev >= 0) audio.ringerMode = prev
                p.edit().remove(Alarms.KEY_PREV_RINGER).apply()
            }
        } catch (_: SecurityException) { }
    }
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(ctx: Context, intent: Intent) {
        Alarms.restore(ctx)
        Alarms.updateWidgets(ctx)
    }
}
