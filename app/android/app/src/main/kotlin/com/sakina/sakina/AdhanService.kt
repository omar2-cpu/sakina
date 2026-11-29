package com.sakina.sakina

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.io.File

/** خدمة أمامية بتشغّل الأذان كامل، مع زرار "إيقاف" في الإشعار */
class AdhanService : Service() {
    private var player: MediaPlayer? = null

    companion object {
        const val CHANNEL = "adhan_v1"
        const val NOTIF_ID = 7001
        const val ACTION_STOP = "com.sakina.STOP_ADHAN"

        fun start(ctx: Context, o: JSONObject) {
            val i = Intent(ctx, AdhanService::class.java).putExtra("payload", o.toString())
            try {
                if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(i) else ctx.startService(i)
            } catch (e: Exception) {
                // لو النظام منع الخدمة: إشعار عادي على الأقل
                ensureChannel(ctx)
                ctx.getSystemService(NotificationManager::class.java)
                    .notify(NOTIF_ID, build(ctx, o.optString("title"), o.optString("body"), false))
            }
        }

        fun stop(ctx: Context) = ctx.stopService(Intent(ctx, AdhanService::class.java))

        fun ensureChannel(ctx: Context) {
            if (Build.VERSION.SDK_INT < 26) return
            val nm = ctx.getSystemService(NotificationManager::class.java)
            if (nm.getNotificationChannel(CHANNEL) != null) return
            val ch = NotificationChannel(CHANNEL, "الأذان", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "إشعار دخول وقت الصلاة"
                setSound(null, null) // الصوت بتشغله الخدمة نفسها
                enableVibration(true)
            }
            nm.createNotificationChannel(ch)
        }

        fun build(ctx: Context, title: String, body: String, withStop: Boolean): Notification {
            val open = PendingIntent.getActivity(ctx, 0,
                ctx.packageManager.getLaunchIntentForPackage(ctx.packageName),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val b = (if (Build.VERSION.SDK_INT >= 26) Notification.Builder(ctx, CHANNEL) else Notification.Builder(ctx))
                .setSmallIcon(R.drawable.ic_stat_mosque)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(open)
                .setCategory(Notification.CATEGORY_ALARM)
                .setAutoCancel(true)
            if (withStop) {
                val stop = PendingIntent.getService(ctx, 1,
                    Intent(ctx, AdhanService::class.java).setAction(ACTION_STOP),
                    PendingIntent.FLAG_IMMUTABLE)
                b.addAction(Notification.Action.Builder(null, "إيقاف الأذان", stop).build())
                b.setDeleteIntent(stop)
            }
            return b.build()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) { stopSelf(); return START_NOT_STICKY }
        val o = JSONObject(intent?.getStringExtra("payload") ?: "{}")
        ensureChannel(this)
        val n = build(this, o.optString("title", "حان وقت الصلاة"), o.optString("body", ""), true)
        if (Build.VERSION.SDK_INT >= 29) startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(NOTIF_ID, n)

        val audio = getSystemService(AudioManager::class.java)
        val silentPhone = audio.ringerMode != AudioManager.RINGER_MODE_NORMAL
        val sound = o.optString("sound", "raw:adhan_fakhry")
        if (sound == "none" || (o.optBoolean("respectSilent", true) && silentPhone)) {
            // نسيب الإشعار ظاهر من غير صوت
            stopForeground(STOP_FOREGROUND_DETACH); stopSelf(); return START_NOT_STICKY
        }
        play(sound)
        return START_NOT_STICKY
    }

    private fun play(sound: String) {
        player?.release()
        val mp = MediaPlayer()
        mp.setAudioAttributes(AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH).build())
        try {
            when {
                sound.startsWith("raw:") -> {
                    val id = resources.getIdentifier(sound.removePrefix("raw:"), "raw", packageName)
                    val afd = resources.openRawResourceFd(if (id != 0) id else R.raw.adhan_fakhry)
                    mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length); afd.close()
                }
                sound.startsWith("file:") -> mp.setDataSource(this, Uri.fromFile(File(sound.removePrefix("file:"))))
            }
            mp.setOnCompletionListener { stopSelf() }
            mp.setOnErrorListener { _, _, _ -> stopSelf(); true }
            mp.prepare(); mp.start()
            player = mp
        } catch (e: Exception) { mp.release(); stopSelf() }
    }

    override fun onDestroy() {
        player?.run { try { stop() } catch (_: Exception) {}; release() }
        player = null
        super.onDestroy()
    }
}
