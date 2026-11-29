package com.sakina.sakina

import android.annotation.SuppressLint
import android.content.Context
import android.location.Location
import android.location.LocationListener
import android.location.LocationManager
import android.os.Build
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper

/**
 * تحديد الموقع بخدمة أندرويد نفسها (LocationManager) من غير مكتبات جوجل المغلقة،
 * عشان التطبيق يبقى مقبول في المتاجر المفتوحة المصدر (F-Droid / IzzyOnDroid).
 * الإذن بيتطلب من Dart قبل ما ننادي هنا.
 */
object NativeLocation {
    @SuppressLint("MissingPermission")
    fun get(ctx: Context, done: (Location?) -> Unit) {
        val lm = ctx.getSystemService(LocationManager::class.java)
        val providers = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.GPS_PROVIDER, LocationManager.PASSIVE_PROVIDER)
            .filter { try { lm.isProviderEnabled(it) } catch (_: Exception) { false } }

        // آخر موقع معروف لو حديث (أقل من ساعة) — كفاية لمواقيت الصلاة
        val last = providers.mapNotNull { try { lm.getLastKnownLocation(it) } catch (_: SecurityException) { null } }
            .maxByOrNull { it.time }
        if (last != null && System.currentTimeMillis() - last.time < 60 * 60 * 1000) return done(last)

        val provider = providers.firstOrNull { it != LocationManager.PASSIVE_PROVIDER } ?: return done(last)
        val handler = Handler(Looper.getMainLooper())
        var finished = false
        fun finish(l: Location?) { if (!finished) { finished = true; done(l ?: last) } }

        try {
            if (Build.VERSION.SDK_INT >= 30) {
                val cancel = CancellationSignal()
                lm.getCurrentLocation(provider, cancel, ctx.mainExecutor) { finish(it) }
                handler.postDelayed({ cancel.cancel(); finish(null) }, 20_000)
            } else {
                val listener = object : LocationListener {
                    override fun onLocationChanged(l: Location) { lm.removeUpdates(this); finish(l) }
                    @Deprecated("") override fun onStatusChanged(p: String?, s: Int, e: android.os.Bundle?) {}
                    override fun onProviderEnabled(p: String) {}
                    override fun onProviderDisabled(p: String) {}
                }
                @Suppress("DEPRECATION")
                lm.requestSingleUpdate(provider, listener, Looper.getMainLooper())
                handler.postDelayed({ lm.removeUpdates(listener); finish(null) }, 20_000)
            }
        } catch (_: SecurityException) {
            finish(null)
        }
    }
}
