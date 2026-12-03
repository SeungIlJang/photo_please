package com.photoplease.app

import android.app.Activity
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.widget.ScrollView
import android.widget.TextView

/** Plain screen, in a separate process, that prints a crash for capturing. */
class CrashActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val version = try {
            packageManager.getPackageInfo(packageName, 0).versionName
        } catch (_: Throwable) {
            "?"
        }
        val trace = intent.getStringExtra(EXTRA_TRACE) ?: "(no details)"
        val pad = (16 * resources.displayMetrics.density).toInt()
        val text = TextView(this).apply {
            text = "앱 오류 / App crash\n" +
                "이 화면을 캡처해 전달해 주세요. / Please capture this screen.\n" +
                "$version · Android ${Build.VERSION.RELEASE} · ${Build.MODEL}\n\n$trace"
            setTextColor(Color.WHITE)
            textSize = 12f
            setTextIsSelectable(true)
            setPadding(pad, pad, pad, pad)
        }
        setContentView(
            ScrollView(this).apply {
                setBackgroundColor(Color.rgb(0x2a, 0, 0))
                fitsSystemWindows = true
                addView(text)
            },
        )
    }

    companion object {
        const val EXTRA_TRACE = "trace"
    }
}
