package com.sakina.sakina

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/native").setMethodCallHandler { call, result ->
            val ctx = applicationContext
            when (call.method) {
                "scheduleAlarms" -> { Alarms.schedule(ctx, call.arguments as String); result.success(true) }
                "setWidgetData" -> {
                    Alarms.prefs(ctx).edit().putString(Alarms.KEY_WIDGET, call.arguments as String).apply()
                    try { Alarms.updateWidgets(ctx) } catch (e: Exception) { android.util.Log.e("Sakina", "updateWidgets", e) }
                    result.success(true)
                }
                "setCountdownNotif" -> {
                    try {
                        Alarms.prefs(ctx).edit().putBoolean(NextPrayerNotif.KEY, call.arguments as Boolean).apply()
                        NextPrayerNotif.update(ctx)
                    } catch (e: Exception) { android.util.Log.e("Sakina", "setCountdownNotif", e) }
                    result.success(true)
                }
                "canExact" -> result.success(Alarms.canExact(ctx))
                "openExactSettings" -> {
                    if (Build.VERSION.SDK_INT >= 31) startActivity(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.parse("package:$packageName")))
                    result.success(true)
                }
                "hasDnd" -> result.success(Alarms.hasDndAccess(ctx))
                "openDndSettings" -> { startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS)); result.success(true) }
                "batteryOptimized" -> {
                    val pm = getSystemService(PowerManager::class.java)
                    result.success(!pm.isIgnoringBatteryOptimizations(packageName))
                }
                "openBatterySettings" -> { startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)); result.success(true) }
                "previewAdhan" -> {
                    AdhanService.start(ctx, JSONObject().put("title", "تجربة صوت الأذان").put("body", "اضغط إيقاف لإنهاء التجربة")
                        .put("sound", call.arguments as String).put("respectSilent", false))
                    result.success(true)
                }
                "stopAdhan" -> { AdhanService.stop(ctx); result.success(true) }
                "testAdhan" -> {
                    val o = JSONObject(call.arguments as String)
                    Alarms.scheduleOne(ctx, o.put("id", 999).put("kind", "adhan").put("at", System.currentTimeMillis() + o.optLong("delay", 60000)))
                    result.success(true)
                }
                "adhanStatus" -> {
                    val n = Alarms.nextAdhan(ctx)
                    result.success(mapOf(
                        "count" to Alarms.adhanCount(ctx),
                        "nextAt" to (n?.getLong("at") ?: 0L),
                        "nextTitle" to (n?.optString("title") ?: ""),
                        "manufacturer" to Build.MANUFACTURER.lowercase(),
                        "sdk" to Build.VERSION.SDK_INT,
                        "fullScreen" to (Build.VERSION.SDK_INT < 34 || getSystemService(android.app.NotificationManager::class.java).canUseFullScreenIntent()),
                    ))
                }
                "permState" -> {
                    val pm = getSystemService(PowerManager::class.java)
                    val nm = getSystemService(android.app.NotificationManager::class.java)
                    val miui = OemSettings.miuiOps(ctx)
                    result.success(mapOf(
                        "manufacturer" to Build.MANUFACTURER.lowercase(),
                        "sdk" to Build.VERSION.SDK_INT,
                        "notifications" to nm.areNotificationsEnabled(),
                        "exact" to Alarms.canExact(ctx),
                        "battery" to pm.isIgnoringBatteryOptimizations(packageName),
                        "fullScreen" to (Build.VERSION.SDK_INT < 34 || nm.canUseFullScreenIntent()),
                        "dnd" to Alarms.hasDndAccess(ctx),
                        "install" to SelfUpdater.canInstall(ctx),
                        "miuiLock" to miui["lockScreen"],
                        "miuiBackground" to miui["background"],
                    ))
                }
                "requestBattery" -> {
                    try {
                        startActivity(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")))
                    } catch (_: Exception) {
                        startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                    }
                    result.success(true)
                }
                "openNotificationSettings" -> {
                    val i = if (Build.VERSION.SDK_INT >= 26) Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                            else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                    startActivity(i); result.success(true)
                }
                "openMiuiPermissions" -> result.success(OemSettings.openMiuiOtherPermissions(this))
                "openAutostart" -> result.success(OemSettings.openAutostart(this))
                "openAppDetails" -> {
                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                    result.success(true)
                }
                "openFullScreenSettings" -> {
                    if (Build.VERSION.SDK_INT >= 34) startActivity(Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, Uri.parse("package:$packageName")))
                    result.success(true)
                }
                "abi" -> result.success(Build.SUPPORTED_ABIS.firstOrNull() ?: "arm64-v8a")
                "canInstall" -> result.success(SelfUpdater.canInstall(ctx))
                "openInstallPermission" -> { SelfUpdater.openInstallPermission(this); result.success(true) }
                "installApk" -> {
                    try { SelfUpdater.install(ctx, call.arguments as String); result.success(true) }
                    catch (e: Exception) { result.error("install", e.message, null) }
                }
                "getLocation" -> NativeLocation.get(ctx) { loc ->
                    runOnUiThread {
                        if (loc == null) result.success(null)
                        else result.success(mapOf("lat" to loc.latitude, "lng" to loc.longitude))
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
