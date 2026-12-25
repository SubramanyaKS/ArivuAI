package com.subramanya.arivu_ai

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val KEEP_ALIVE_CHANNEL = "com.subramanya.arivu_ai/keep_alive"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            KEEP_ALIVE_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val title = call.argument<String>("title") ?: "Arivu AI"
                    val text = call.argument<String>("text") ?: "Generating offline response..."
                    try {
                        val intent = Intent(this, InferenceKeepAliveService::class.java).apply {
                            action = InferenceKeepAliveService.ACTION_START
                            putExtra(InferenceKeepAliveService.EXTRA_TITLE, title)
                            putExtra(InferenceKeepAliveService.EXTRA_TEXT, text)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        // Gracefully ignore Android 12+ background start restrictions
                        result.success(false)
                    }
                }
                "stop" -> {
                    try {
                        val intent = Intent(this, InferenceKeepAliveService::class.java).apply {
                            action = InferenceKeepAliveService.ACTION_STOP
                        }
                        stopService(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
