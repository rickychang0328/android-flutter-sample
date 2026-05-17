# android_flutter_sample

Android（Kotlin）與 iOS（Swift）透過同一組 **MethodChannel** 與 Flutter 雙向通訊的範例專案。

## MethodChannel

| 項目 | 值 |
|------|-----|
| 名稱 | `com.example.android_flutter_sample/native` |
| Dart | `lib/platform_bridge.dart` |
| Android | `android/.../NativeBridge.kt`（於 `MainActivity` 註冊） |
| iOS | `ios/Runner/NativeBridge.swift`（於 `AppDelegate` 註冊） |

### 方法對照

| Method | 方向 | 說明 |
|--------|------|------|
| `getPlatformVersion` | Flutter → Native | 回傳 `Android x` 或 `iOS x` |
| `addNumbers` | Flutter → Native | 參數 `{ a, b }`，回傳整數和 |
| `startNativeTicker` | Flutter → Native | 啟動每秒計時 |
| `stopNativeTicker` | Flutter → Native | 停止計時 |
| `onNativeTick` | Native → Flutter | 參數 `{ count }` |

## 執行

```bash
# Android
flutter run -d android

# iOS（需 macOS + Xcode）
flutter run -d ios
```

## 架構示意

```
lib/platform_bridge.dart  ←── 共用 Dart API
         │
         ├── Android: NativeBridge.kt ← MainActivity.configureFlutterEngine
         └── iOS:     NativeBridge.swift ← AppDelegate.didInitializeImplicitFlutterEngine
```
