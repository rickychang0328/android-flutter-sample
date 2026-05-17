import Flutter
import UIKit

/// Mirrors [NativeBridge.kt]: same MethodChannel name, methods, and tick interval.
final class NativeBridge {
  static let channelName = "com.example.android_flutter_sample/native"
  private static let tickIntervalSeconds: TimeInterval = 1.0

  private let channel: FlutterMethodChannel
  private var tickCount = 0
  private var tickerRunning = false
  private var tickTimer: Timer?

  init(binaryMessenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: Self.channelName,
      binaryMessenger: binaryMessenger
    )
  }

  func attach() {
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        return
      }
      switch call.method {
      case "getPlatformVersion":
        result(self.handleGetPlatformVersion())
      case "addNumbers":
        result(self.handleAddNumbers(call))
      case "startNativeTicker":
        self.startTicker()
        result(nil)
      case "stopNativeTicker":
        self.stopTicker()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func detach() {
    stopTicker()
    channel.setMethodCallHandler(nil)
  }

  private func handleGetPlatformVersion() -> String {
    return "iOS \(UIDevice.current.systemVersion)"
  }

  private func handleAddNumbers(_ call: FlutterMethodCall) -> Int {
    let a = Self.intArgument(from: call, key: "a")
    let b = Self.intArgument(from: call, key: "b")
    return a + b
  }

  private func startTicker() {
    guard !tickerRunning else {
      return
    }
    tickCount = 0
    tickerRunning = true
    scheduleNextTick()
  }

  private func stopTicker() {
    tickerRunning = false
    tickTimer?.invalidate()
    tickTimer = nil
  }

  private func scheduleNextTick() {
    tickTimer = Timer.scheduledTimer(
      withTimeInterval: Self.tickIntervalSeconds,
      repeats: false
    ) { [weak self] _ in
      self?.fireTick()
    }
  }

  private func fireTick() {
    guard tickerRunning else {
      return
    }
    tickCount += 1
    channel.invokeMethod("onNativeTick", arguments: ["count": tickCount])
    scheduleNextTick()
  }

  private static func intArgument(from call: FlutterMethodCall, key: String) -> Int {
    guard let args = call.arguments as? [String: Any],
          let value = args[key]
    else {
      return 0
    }
    if let intValue = value as? Int {
      return intValue
    }
    if let number = value as? NSNumber {
      return number.intValue
    }
    return 0
  }
}
