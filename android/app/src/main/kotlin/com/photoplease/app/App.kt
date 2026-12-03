package com.photoplease.app

import android.app.Application
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Process
import android.util.Log
import kotlin.system.exitProcess

/**
 * Shows uncaught Java/Kotlin crashes on screen so they can be captured.
 * This covers failures that happen before Flutter starts, which the Dart
 * error screen cannot see.
 */
class App : Application() {
    override fun attachBaseContext(base: Context) {
        super.attachBaseContext(base)
        // The crash screen runs in its own process; it must not report itself.
        if (Build.VERSION.SDK_INT >= 28 && getProcessName().endsWith(":crash")) return

        // Installed here because content providers start before onCreate.
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, error ->
            try {
                startActivity(
                    Intent(this, CrashActivity::class.java)
                        .putExtra(
                            CrashActivity.EXTRA_TRACE,
                            Log.getStackTraceString(error).take(60_000),
                        )
                        .addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK,
                        ),
                )
            } catch (_: Throwable) {
                previous?.uncaughtException(thread, error)
            }
            Process.killProcess(Process.myPid())
            exitProcess(10)
        }
    }
}
