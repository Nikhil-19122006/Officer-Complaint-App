package com.example.flutter_basics
import android.os.SystemClock
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
class MainActivity: FlutterActivity() {
    private val CHANNEL = "device_uptime"
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "getUptime") {
                // Get the uptime in milliseconds and convert it to seconds
                val uptimeSeconds = (SystemClock.elapsedRealtime() / 1000).toInt()
                result.success(uptimeSeconds)
            } else {
                result.notImplemented()
            }
        }
    }
}