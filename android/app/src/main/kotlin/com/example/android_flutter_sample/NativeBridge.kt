package com.example.android_flutter_sample

import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class NativeBridge(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private val handler = Handler(Looper.getMainLooper())
    private var tickCount = 0
    private var tickerRunning = false
    private val tickRunnable = object : Runnable {
        override fun run() {
            if (!tickerRunning) {
                return
            }
            tickCount += 1
            channel.invokeMethod(
                "onNativeTick",
                mapOf("count" to tickCount),
            )
            handler.postDelayed(this, TICK_INTERVAL_MS)
        }
    }

    fun attach() {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPlatformVersion" -> {
                    result.success("Android ${Build.VERSION.RELEASE}")
                }
                "addNumbers" -> {
                    val a = call.argument<Int>("a") ?: 0
                    val b = call.argument<Int>("b") ?: 0
                    result.success(a + b)
                }
                "startNativeTicker" -> {
                    if (!tickerRunning) {
                        tickCount = 0
                        tickerRunning = true
                        handler.post(tickRunnable)
                    }
                    result.success(null)
                }
                "stopNativeTicker" -> {
                    tickerRunning = false
                    handler.removeCallbacks(tickRunnable)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun detach() {
        tickerRunning = false
        handler.removeCallbacks(tickRunnable)
        channel.setMethodCallHandler(null)
    }

    companion object {
        const val CHANNEL = "com.example.android_flutter_sample/native"
        private const val TICK_INTERVAL_MS = 1000L
    }
}
