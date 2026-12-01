package com.sakina.sakina

import android.app.Activity
import android.content.ComponentName
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings

/** فتح شاشة "التشغيل التلقائي / التطبيقات المحمية" حسب شركة الموبايل */
object OemSettings {
    private val candidates = listOf(
        // شاومي / ريدمي / بوكو
        ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity"),
        // أوبو / ريلمي / ون بلس
        ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity"),
        ComponentName("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity"),
        ComponentName("com.oplus.safecenter", "com.oplus.safecenter.startupapp.StartupAppListActivity"),
        // فيفو
        ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"),
        ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager"),
        // هواوي / أونر
        ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity"),
        ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.optimize.process.ProtectActivity"),
        // سامسونج: صفحة البطارية
        ComponentName("com.samsung.android.lool", "com.samsung.android.sm.battery.ui.BatteryActivity"),
        // إنفنكس / تكنو
        ComponentName("com.transsion.phonemaster", "com.cyin.himgr.autostart.AutoStartActivity"),
    )

    /**
     * حالة أذونات شاومي الخاصة (مش موجودة في أندرويد العادي):
     * 10020 = العرض على شاشة القفل، 10021 = فتح شاشات من الخلفية.
     * بنقراها بالـ reflection؛ لو مش متاحة بنرجّع null (مش معروف).
     */
    fun miuiOps(ctx: android.content.Context): Map<String, Boolean?> {
        fun check(op: Int): Boolean? = try {
            val ops = ctx.getSystemService(android.app.AppOpsManager::class.java)
            val m = android.app.AppOpsManager::class.java.getMethod("checkOpNoThrow",
                Int::class.javaPrimitiveType, Int::class.javaPrimitiveType, String::class.java)
            (m.invoke(ops, op, android.os.Process.myUid(), ctx.packageName) as Int) == android.app.AppOpsManager.MODE_ALLOWED
        } catch (_: Throwable) { null }
        return mapOf("lockScreen" to check(10020), "background" to check(10021))
    }

    /** شاومي: صفحة "أذونات أخرى" (العرض على شاشة القفل + فتح النوافذ من الخلفية) */
    fun openMiuiOtherPermissions(a: Activity): Boolean {
        val intents = listOf(
            Intent("miui.intent.action.APP_PERM_EDITOR")
                .setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.PermissionsEditorActivity")
                .putExtra("extra_pkgname", a.packageName),
            Intent("miui.intent.action.APP_PERM_EDITOR")
                .setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.AppPermissionsEditorActivity")
                .putExtra("extra_pkgname", a.packageName),
        )
        for (i in intents) {
            try { a.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); return true } catch (_: Exception) { }
        }
        a.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${a.packageName}")))
        return false
    }

    fun openAutostart(a: Activity): Boolean {
        for (c in candidates) {
            try {
                a.startActivity(Intent().setComponent(c).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                return true
            } catch (_: Exception) { }
        }
        // مفيش شاشة خاصة: نفتح صفحة التطبيق
        a.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${a.packageName}")))
        return false
    }
}
