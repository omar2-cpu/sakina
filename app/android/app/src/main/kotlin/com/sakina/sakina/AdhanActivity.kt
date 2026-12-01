package com.sakina.sakina

import android.app.Activity
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.view.KeyEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject

/**
 * شاشة الأذان: بتظهر وقت الأذان حتى لو الموبايل مقفول، فيها اسم الصلاة والوقت وزرار إيقاف كبير.
 * مكتوبة بأندرويد مباشرة (من غير Flutter) عشان تفتح فورًا حتى لو التطبيق مقفول تمامًا.
 */
class AdhanActivity : Activity() {
    private val stopped = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) = finish()
    }

    private fun dp(v: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= 27) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON)
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.statusBarColor = Color.parseColor("#1E9A5E")
        window.navigationBarColor = Color.parseColor("#0F5A37")

        // لو الأذان خلص قبل ما الشاشة تفتح
        if (!AdhanService.isPlaying) { finish(); return }
        val o = JSONObject(intent.getStringExtra("payload") ?: AdhanService.current?.toString() ?: "{}")

        val gold = Color.parseColor("#D8B26A")
        val cream = Color.parseColor("#F6F1E7")
        val kufi = try { resources.getFont(R.font.noto_kufi) } catch (_: Throwable) { Typeface.DEFAULT_BOLD }

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            layoutDirection = View.LAYOUT_DIRECTION_RTL
            setPadding(dp(32f).toInt(), dp(48f).toInt(), dp(32f).toInt(), dp(48f).toInt())
            background = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.parseColor("#1E9A5E"), Color.parseColor("#0F5A37")))
        }
        fun text(s: String, size: Float, color: Int, bold: Boolean = false, top: Float = 0f) = TextView(this).apply {
            text = s
            setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
            setTextColor(color)
            typeface = if (bold) Typeface.create(kufi, Typeface.BOLD) else kufi
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT)
                .apply { topMargin = dp(top).toInt() }
        }

        // شعار سكينة جوه دايرة
        val badge = android.widget.FrameLayout(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setStroke(dp(1.5f).toInt(), gold)
                setColor(Color.parseColor("#1E9A5E"))
            }
            layoutParams = LinearLayout.LayoutParams(dp(128f).toInt(), dp(128f).toInt())
            addView(android.widget.ImageView(this@AdhanActivity).apply {
                setImageResource(R.drawable.sakina_glyph)
                scaleType = android.widget.ImageView.ScaleType.FIT_CENTER
                layoutParams = android.widget.FrameLayout.LayoutParams(dp(70f).toInt(), dp(92f).toInt(), Gravity.CENTER)
            })
        }
        root.addView(badge)
        root.addView(text(o.optString("title", "حان وقت الصلاة"), 26f, cream, bold = true, top = 32f))
        root.addView(text(o.optString("body", ""), 16f, Color.parseColor("#B3F6F1E7"), top = 8f))
        root.addView(text("اللَّهُ أَكْبَرُ، اللَّهُ أَكْبَرُ", 20f, gold, top = 28f))

        val stopBtn = TextView(this).apply {
            text = "إيقاف الأذان"
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 18f)
            setTextColor(Color.parseColor("#0F5A37"))
            typeface = Typeface.create(kufi, Typeface.BOLD)
            gravity = Gravity.CENTER
            background = GradientDrawable().apply { cornerRadius = dp(32f); setColor(cream) }
            layoutParams = LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, dp(60f).toInt())
                .apply { topMargin = dp(56f).toInt() }
            setOnClickListener { stopAdhan() }
        }
        root.addView(stopBtn)
        root.addView(text("أو اضغط أي زرار صوت", 13f, Color.parseColor("#99F6F1E7"), top = 14f))

        val openApp = text("فتح سكينة", 14f, gold, top = 24f).apply {
            setOnClickListener {
                packageManager.getLaunchIntentForPackage(packageName)?.let { startActivity(it) }
                finish()
            }
        }
        root.addView(openApp)
        setContentView(root)

        val f = IntentFilter(AdhanService.ACTION_STOPPED)
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(stopped, f, Context.RECEIVER_NOT_EXPORTED) else registerReceiver(stopped, f)
    }

    private fun stopAdhan() {
        AdhanService.stop(this)
        // نفك القفل لو مفيش باسورد، عشان المستخدم يكمّل عادي
        if (Build.VERSION.SDK_INT >= 26) getSystemService(KeyguardManager::class.java).requestDismissKeyguard(this, null)
        finish()
    }

    /** زراير الصوت وهي الشاشة دي مفتوحة = إيقاف */
    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) { stopAdhan(); return true }
        return super.onKeyDown(keyCode, event)
    }

    override fun onDestroy() {
        try { unregisterReceiver(stopped) } catch (_: Exception) {}
        super.onDestroy()
    }
}
