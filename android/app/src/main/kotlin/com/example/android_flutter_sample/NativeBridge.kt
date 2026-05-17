package com.example.android_flutter_sample

import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Mirrors [NativeBridge.swift]: same MethodChannel name, methods, and tick interval.
 */
class NativeBridge(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL_NAME)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var tickCount = 0
    private var tickerRunning = false

    private val tickRunnable = Runnable { fireTick() }

    fun attach() {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPlatformVersion" -> result.success(handleGetPlatformVersion())
                "addNumbers" -> result.success(handleAddNumbers(call))
                "startNativeTicker" -> {
                    startTicker()
                    result.success(null)
                }
                "stopNativeTicker" -> {
                    stopTicker()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun detach() {
        stopTicker()
        channel.setMethodCallHandler(null)
    }

    private fun handleGetPlatformVersion(): String =
        "Android ${Build.VERSION.RELEASE}"

    private fun handleAddNumbers(call: MethodCall): Int {
        val a = intArgument(call, "a")
        val b = intArgument(call, "b")
        return a + b
    }

    private fun startTicker() {
        if (tickerRunning) {
            return
        }
        tickCount = 0
        tickerRunning = true
        scheduleNextTick()
    }

    private fun stopTicker() {
        tickerRunning = false
        mainHandler.removeCallbacks(tickRunnable)
    }

    private fun scheduleNextTick() {
        mainHandler.postDelayed(tickRunnable, TICK_INTERVAL_MS)
    }

    private fun fireTick() {
        if (!tickerRunning) {
            return
        }
        tickCount += 1
        channel.invokeMethod(
            "onNativeTick",
            mapOf("count" to tickCount),
        )
        scheduleNextTick()
    }

    private fun intArgument(call: MethodCall, key: String): Int {
        val args = call.arguments as? Map<*, *> ?: return 0
        return when (val value = args[key]) {
            is Int -> value
            is Number -> value.toInt()
            else -> 0
        }
    }

    companion object {
        const val CHANNEL_NAME = "com.example.android_flutter_sample/native"
        private const val TICK_INTERVAL_MS = 1000L
    }
}
