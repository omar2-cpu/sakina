package com.sakina.sakina

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import org.json.JSONObject
import java.io.File

/**
 * خدمة الأذان: بتشغّل الأذان كامل، وبتعرض شاشة الأذان (حتى فوق شاشة القفل) زي المنبّه.
 * طرق الإيقاف: زرار "إيقاف" في الشاشة أو الإشعار، أي زرار صوت، أو سحب الإشعار.
 * (زرار القفل مش بيوقفه عن قصد: عشان لو الشاشة طفت لوحدها الأذان يكمّل)
 */
class AdhanService : Service() {
    private var player: MediaPlayer? = null
    private var keysReceiver: BroadcastReceiver? = null
    private var startVolume = -1

    companion object {
        const val CHANNEL = "adhan_v2"
        const val NOTIF_ID = 7001
        const val ACTION_STOP = "com.sakina.STOP_ADHAN"
        const val ACTION_STOPPED = "com.sakina.ADHAN_STOPPED"
        @Volatile var isPlaying = false
        @Volatile var current: JSONObject? = null

        fun start(ctx: Context, o: JSONObject) {
            val i = Intent(ctx, AdhanService::class.java).putExtra("payload", o.toString())
            try {
                if (Build.VERSION.SDK_INT >= 26) ctx.startForegroundService(i) else ctx.startService(i)
            } catch (e: Exception) {
                // لو النظام منع الخدمة: إشعار عادي على الأقل
                ensureChannel(ctx)
                ctx.getSystemService(NotificationManager::class.java)
                    .notify(NOTIF_ID, build(ctx, o, false))
            }
        }

        fun stop(ctx: Context) = ctx.startService(Intent(ctx, AdhanService::class.java).setAction(ACTION_STOP))

        fun ensureChannel(ctx: Context) {
            if (Build.VERSION.SDK_INT < 26) return
            val nm = ctx.getSystemService(NotificationManager::class.java)
            nm.deleteNotificationChannel("adhan_v1") // القناة القديمة
            if (nm.getNotificationChannel(CHANNEL) != null) return
            val ch = NotificationChannel(CHANNEL, "الأذان", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "دخول وقت الصلاة"
                setSound(null, null) // الصوت بتشغّله الخدمة نفسها
                enableVibration(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setBypassDnd(false)
            }
            nm.createNotificationChannel(ch)
        }

        fun build(ctx: Context, o: JSONObject, playing: Boolean): Notification {
            val screen = Intent(ctx, AdhanActivity::class.java)
                .putExtra("payload", o.toString())
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_NO_USER_ACTION)
            val full = PendingIntent.getActivity(ctx, 2, screen, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
            val b = (if (Build.VERSION.SDK_INT >= 26) Notification.Builder(ctx, CHANNEL) else Notification.Builder(ctx))
                .setSmallIcon(R.drawable.ic_stat_mosque)
                .setContentTitle(o.optString("title", "حان وقت الصلاة"))
                .setContentText(if (playing) "اضغط أي زرار صوت لإيقاف الأذان" else o.optString("body"))
                .setSubText(o.optString("body"))
                .setContentIntent(full)
                .setCategory(Notification.CATEGORY_ALARM)
                .setVisibility(Notification.VISIBILITY_PUBLIC)
                .setColor(0xFF1F4D3F.toInt())
                .setAutoCancel(!playing)
            if (playing) {
                b.setFullScreenIntent(full, true)
                b.setOngoing(true)
                val stop = PendingIntent.getService(ctx, 1,
                    Intent(ctx, AdhanService::class.java).setAction(ACTION_STOP), PendingIntent.FLAG_IMMUTABLE)
                b.addAction(Notification.Action.Builder(null, "إيقاف الأذان", stop).build())
                b.setDeleteIntent(stop)
            }
            return b.build()
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) { finishAdhan(); return START_NOT_STICKY }
        val o = JSONObject(intent?.getStringExtra("payload") ?: "{}")
        ensureChannel(this)

        val audio = getSystemService(AudioManager::class.java)
        val silentPhone = audio.ringerMode != AudioManager.RINGER_MODE_NORMAL
        val sound = o.optString("sound", "raw:adhan_fakhry")
        val willPlay = !(sound == "none" || (o.optBoolean("respectSilent", true) && silentPhone))

        val n = build(this, o, willPlay)
        if (Build.VERSION.SDK_INT >= 29) startForeground(NOTIF_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK)
        else startForeground(NOTIF_ID, n)

        if (!willPlay) {
            // الموبايل صامت: إشعار بس من غير صوت ومن غير شاشة
            stopForeground(STOP_FOREGROUND_DETACH); stopSelf(); return START_NOT_STICKY
        }
        current = o
        isPlaying = true
        wakeScreen()
        listenForKeys(audio)
        play(sound)
        // لو الشاشة شغالة والمستخدم بيستخدم الموبايل، أندرويد بيعرض إشعار منبثق بدل الشاشة الكاملة.
        // نحاول نفتح الشاشة كمان (بتنجح لما التطبيق مفتوح أو الصلاحية متاحة).
        try { startActivity(Intent(this, AdhanActivity::class.java).putExtra("payload", o.toString()).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (_: Exception) {}
        return START_NOT_STICKY
    }

    /** ننوّر الشاشة لحظة الأذان (لو كانت طافية) عشان شاشة الأذان تظهر فوق شاشة القفل */
    @Suppress("DEPRECATION")
    private fun wakeScreen() {
        try {
            val pm = getSystemService(PowerManager::class.java)
            if (pm.isInteractive) return
            pm.newWakeLock(
                PowerManager.FULL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP or PowerManager.ON_AFTER_RELEASE,
                "sakina:adhan"
            ).acquire(15_000)
        } catch (_: Exception) { }
    }

    /** زرار الصوت = إيقاف الأذان (زي المنبّه) */
    private fun listenForKeys(audio: AudioManager) {
        startVolume = audio.getStreamVolume(AudioManager.STREAM_ALARM)
        val r = object : BroadcastReceiver() {
            override fun onReceive(c: Context, i: Intent) {
                when (i.action) {
                    "android.media.VOLUME_CHANGED_ACTION" -> {
                        // أي ضغطة على زرار الصوت (رفع أو خفض) بتوقف الأذان
                        val type = i.getIntExtra("android.media.EXTRA_VOLUME_STREAM_TYPE", -1)
                        if (type == AudioManager.STREAM_ALARM || type == AudioManager.STREAM_MUSIC || type == AudioManager.STREAM_RING) finishAdhan()
                    }
                }
            }
        }
        val f = IntentFilter().apply {
            addAction("android.media.VOLUME_CHANGED_ACTION")
        }
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(r, f, Context.RECEIVER_EXPORTED) else registerReceiver(r, f)
        keysReceiver = r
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
            mp.setOnCompletionListener { finishAdhan() }
            mp.setOnErrorListener { _, _, _ -> finishAdhan(); true }
            mp.prepare(); mp.start()
            player = mp
        } catch (e: Exception) { mp.release(); finishAdhan() }
    }

    /** نوقف الصوت ونسيب إشعار عادي فيه وقت الصلاة */
    private fun finishAdhan() {
        if (!isPlaying && player == null) { stopSelf(); return }
        isPlaying = false
        player?.run { try { stop() } catch (_: Exception) {}; release() }
        player = null
        keysReceiver?.let { try { unregisterReceiver(it) } catch (_: Exception) {} }
        keysReceiver = null
        sendBroadcast(Intent(ACTION_STOPPED).setPackage(packageName))
        val o = current
        stopForeground(STOP_FOREGROUND_REMOVE)
        if (o != null) getSystemService(NotificationManager::class.java).notify(NOTIF_ID, build(this, o, false))
        current = null
        stopSelf()
    }

    override fun onDestroy() {
        if (isPlaying) finishAdhan()
        super.onDestroy()
    }
}
