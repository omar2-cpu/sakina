package com.sakina.sakina

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sakina/native").setMethodCallHandler { call, result ->
            val ctx = applicationContext
            when (call.method) {
                "scheduleAlarms" -> { Alarms.schedule(ctx, call.arguments as String); result.success(true) }
                "setWidgetData" -> {
                    Alarms.prefs(ctx).edit().putString(Alarms.KEY_WIDGET, call.arguments as String).apply()
                    Alarms.updateWidgets(ctx); result.success(true)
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
