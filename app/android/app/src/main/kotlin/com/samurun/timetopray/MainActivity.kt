package com.samurun.timetopray

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The app hands the home-screen widget its days of prayer times (see widget_sync.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "justpray/widget").setMethodCallHandler { call, result ->
            val days = call.argument<List<List<Number>>>("days")
            if (call.method != "save" || days == null) return@setMethodCallHandler result.notImplemented()
            WidgetStore.save(this, days.map { day -> day.map { it.toLong() } })
            PrayerWidget.updateAll(this)
            result.success(null)
        }
        // see device.dart
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "justpray/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "keepAwake" -> {
                    val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                    if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                }
                "open" -> try {
                    startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                } catch (e: ActivityNotFoundException) {
                    // no browser
                }
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
    }
}
