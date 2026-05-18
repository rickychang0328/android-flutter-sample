# 軟體設計文件（SDD）

## 文件資訊

| 項目 | 內容 |
|------|------|
| 專案名稱 | android_flutter_sample |
| 文件版本 | 1.0.0 |
| 文件日期 | 2026-05-18 |
| 應用程式版本 | 1.0.0+1（見 `pubspec.yaml`） |
| 文件語言 | 繁體中文 |
| 存放路徑 | `docs/SDD.md` |

---

## 1. 概述與目標

### 1.1 專案簡介

`android_flutter_sample` 是一個 **Flutter 應用程式**（`project_type: app`，見 `.metadata`），示範如何在 **Android（Kotlin）** 與 **iOS（Swift）** 兩個原生平台上，透過同一組 **MethodChannel** 與 Dart 層進行雙向通訊。Dart 端以 `PlatformBridge` 封裝通道 API，UI 以 `BridgeDemoPage` 提供可操作的示範介面。

本專案**不是** Flutter Module 嵌入既有原生 App（Add-to-App）的架構，而是標準的 Flutter 多平台 App 結構，原生程式碼位於 `android/` 與 `ios/Runner/` 目錄中。

### 1.2 設計目標

| 目標 | 說明 |
|------|------|
| 跨平台一致性 | Android 與 iOS 使用相同 MethodChannel 名稱、方法名稱與參數格式 |
| 職責分離 | Dart API（`PlatformBridge`）、原生橋接（`NativeBridge`）、生命週期掛載（`MainActivity` / `AppDelegate` / `SceneDelegate`）各自獨立 |
| 雙向通訊 | 支援 Flutter → Native 請求/回應，以及 Native → Flutter 主動推送（`onNativeTick`） |
| 可維護性 | Kotlin 與 Swift 實作以註解標明彼此對應，便於同步修改 |

### 1.3 非目標（範圍外）

- 未實作網路 API、持久化儲存、使用者登入等業務功能
- 未使用 Pigeon、FFI 或其他 IPC 機制
- 未提供正式的 Android/iOS 單元測試覆蓋原生橋接邏輯

---

## 2. 系統架構

### 2.1 高階架構

應用程式分為三層：**展示層（Flutter UI）**、**橋接層（Dart `PlatformBridge`）**、**原生層（`NativeBridge`）**。Flutter Engine 由平台嵌入層（Embedding v2）載入，MethodChannel 透過 `BinaryMessenger` 傳遞訊息。

```mermaid
flowchart TB
    subgraph Flutter["Flutter 層"]
        UI["BridgeDemoPage<br/>lib/main.dart"]
        PB["PlatformBridge<br/>lib/platform_bridge.dart"]
        UI --> PB
    end

  subgraph Channel["MethodChannel"]
        MC["com.example.android_flutter_sample/native"]
    end

    subgraph Android["Android 原生層"]
        MA["MainActivity"]
        NBK["NativeBridge.kt"]
        MA --> NBK
    end

    subgraph iOS["iOS 原生層"]
        AD["AppDelegate"]
        SD["SceneDelegate"]
        NBS["NativeBridge.swift"]
        AD --> NBS
        SD --> AD
    end

    PB <-->|invokeMethod / setMethodCallHandler| MC
    MC <--> NBK
    MC <--> NBS
```

### 2.2 執行時序（Flutter → Native）

```mermaid
sequenceDiagram
    participant UI as BridgeDemoPage
    participant PB as PlatformBridge
    participant MC as MethodChannel
    participant NB as NativeBridge (Kotlin/Swift)

    UI->>PB: getPlatformVersion() / addNumbers() / startNativeTicker()
    PB->>MC: invokeMethod(...)
    MC->>NB: onMethodCall
    NB-->>MC: result.success(...)
    MC-->>PB: Future 完成
    PB-->>UI: setState 更新 UI
```

### 2.3 執行時序（Native → Flutter）

```mermaid
sequenceDiagram
    participant NB as NativeBridge
    participant MC as MethodChannel
    participant PB as PlatformBridge handler
    participant UI as BridgeDemoPage

    Note over NB: 每秒 tick（Handler / Timer）
    NB->>MC: invokeMethod("onNativeTick", {count})
    MC->>PB: MethodCall handler
    PB->>UI: _handleNativeEvent → setState
```

### 2.4 生命週期掛載

| 平台 | 掛載時機 | 卸載時機 |
|------|----------|----------|
| Android | `MainActivity.configureFlutterEngine` → `NativeBridge.attach()` | `MainActivity.cleanUpFlutterEngine` → `detach()` |
| iOS | `AppDelegate.application(_:didFinishLaunchingWithOptions:)` 或 `SceneDelegate.scene(_:willConnectTo:)` → `attachNativeBridge()` | `SceneDelegate.sceneDidDisconnect` 或 `applicationWillTerminate` → `detachNativeBridge()` |

iOS 透過 `AppDelegate.attachNativeBridge` 內的 `guard nativeBridge == nil` 避免重複註冊；`SceneDelegate` 在 Scene 連線時亦會嘗試掛載，與 AppDelegate 路徑互補以支援 UIScene 生命週期。

---

## 3. 技術棧

| 層級 | 技術 | 版本 / 備註 |
|------|------|-------------|
| UI 框架 | Flutter（Material 3） | SDK 由本機 Flutter 安裝決定；`.metadata` 記錄 stable channel revision `2c9eb20739dfec95e2c74bd3dfa4601b0a8a36aa` |
| 語言（Dart） | Dart | `environment.sdk: '>=3.3.0 <4.0.0'`（`pubspec.yaml`） |
| Android | Kotlin、Android Gradle Plugin | Kotlin plugin `2.1.0`、AGP `8.7.0`（`android/settings.gradle.kts`） |
| Android 建置 | Gradle | `8.10.2`（`gradle-wrapper.properties`） |
| Android JVM | Java 17 | `compileOptions` / `kotlinOptions.jvmTarget`（`android/app/build.gradle.kts`） |
| iOS | Swift、UIKit、UIScene | `SceneDelegate` 繼承 `FlutterSceneDelegate` |
| 通訊 | `MethodChannel`（`flutter/services.dart`） | 單一通道名稱，雙平台共用 |
| Lint | flutter_lints | `^4.0.0` |
| 圖示 | cupertino_icons | `^1.0.8`（專案中未直接使用於示範 UI） |

Android 的 `minSdk`、`targetSdk`、`compileSdk`、`ndkVersion` 由 Flutter Gradle Plugin 的 `flutter.*` 屬性委派，未在專案內硬編碼具體數值。

---

## 4. 模組與元件設計

### 4.1 模組劃分

```
┌─────────────────────────────────────────────────────────┐
│  lib/                    Flutter 應用邏輯與 UI           │
├─────────────────────────────────────────────────────────┤
│  android/app/            Android 殼層與 Kotlin 橋接      │
├─────────────────────────────────────────────────────────┤
│  ios/Runner/             iOS 殼層與 Swift 橋接           │
├─────────────────────────────────────────────────────────┤
│  test/                   Dart Widget 測試              │
├─────────────────────────────────────────────────────────┤
│  scripts/                開發用模擬器輔助腳本（非執行期）  │
└─────────────────────────────────────────────────────────┘
```

### 4.2 Flutter 元件

| 元件 | 檔案 | 職責 |
|------|------|------|
| `NativeFlutterSampleApp` | `lib/main.dart` | 根 `MaterialApp`，主題與首頁路由 |
| `BridgeDemoPage` | `lib/main.dart` | 示範 UI：按鈕觸發原生呼叫、顯示結果、處理 `PlatformException` |
| `_InfoCard` | `lib/main.dart` | 顯示平台版本、加法結果、原生事件狀態 |
| `PlatformBridge` | `lib/platform_bridge.dart` | MethodChannel 靜態封裝；對外 API 與事件 handler 註冊 |

### 4.3 Android 元件

| 元件 | 檔案 | 職責 |
|------|------|------|
| `MainActivity` | `MainActivity.kt` | 繼承 `FlutterActivity`；建立/銷毀 `NativeBridge` |
| `NativeBridge` | `NativeBridge.kt` | 註冊 MethodChannel handler；實作方法與 ticker |
| `AndroidManifest` | `AndroidManifest.xml` | 宣告 `MainActivity`、`flutterEmbedding=2` |

### 4.4 iOS 元件

| 元件 | 檔案 | 職責 |
|------|------|------|
| `AppDelegate` | `AppDelegate.swift` | 繼承 `FlutterAppDelegate`；管理 `NativeBridge` 實例生命週期 |
| `SceneDelegate` | `SceneDelegate.swift` | UIScene 連線時掛載橋接、斷線時卸載 |
| `NativeBridge` | `NativeBridge.swift` | 與 Kotlin 版對等的通道邏輯 |

---

## 5. 資料流與通訊

### 5.1 MethodChannel 規格

| 項目 | 值 |
|------|-----|
| 通道名稱 | `com.example.android_flutter_sample/native` |
| Dart 定義 | `lib/platform_bridge.dart` → `MethodChannel(...)` |
| Android 常數 | `NativeBridge.CHANNEL_NAME` |
| iOS 常數 | `NativeBridge.channelName` |

### 5.2 方法對照表

| Method | 方向 | 參數 | 回傳 | 說明 |
|--------|------|------|------|------|
| `getPlatformVersion` | Flutter → Native | 無 | `String` | Android：`Android {RELEASE}`；iOS：`iOS {systemVersion}` |
| `addNumbers` | Flutter → Native | `{ "a": int, "b": int }` | `int` | 原生端整數相加 |
| `startNativeTicker` | Flutter → Native | 無 | `null` | 啟動每秒計時推送 |
| `stopNativeTicker` | Flutter → Native | 無 | `null` | 停止計時 |
| `onNativeTick` | Native → Flutter | `{ "count": int }` | 無（事件） | 每秒遞增 count 推送至 Dart handler |

未實作的方法回傳 `notImplemented`（Android）或 `FlutterMethodNotImplemented`（iOS）。

### 5.3 參數序列化與型別

- Dart 呼叫 `addNumbers` 時傳入 `Map<String, int>`。
- 原生端以 `Map` / `[String: Any]` 解析，支援 `Int` 與 `Number`/`NSNumber`，無效或缺漏鍵時預設為 `0`。
- `onNativeTick` 的 `count` 在 Dart `_handleNativeEvent` 中可從 `Map['count']` 或直接 `arguments` 讀取。

### 5.4 Ticker 實作差異

| 平台 | 排程機制 | 間隔 |
|------|----------|------|
| Android | `Handler(Looper.getMainLooper()).postDelayed` | `1000L` ms |
| iOS | `Timer.scheduledTimer`（`repeats: false`，每次 tick 後重新排程） | `1.0` 秒 |

兩端均在 `startNativeTicker` 時重設 `tickCount`，重複啟動時若已在執行則直接返回（冪等）。

### 5.5 Dart 事件處理

- `BridgeDemoPage.initState` 呼叫 `PlatformBridge.setNativeEventHandler(_handleNativeEvent)`。
- `dispose` 時設為 `null`，避免記憶體洩漏。
- UI 層以 `_busy` 旗標防止並發原生呼叫；`PlatformException` 以 `SnackBar` 顯示。

---

## 6. 目錄結構說明

```
android-flutter-sample/
├── lib/
│   ├── main.dart                 # App 入口、示範 UI
│   └── platform_bridge.dart      # MethodChannel Dart API
├── android/
│   ├── app/
│   │   ├── build.gradle.kts
│   │   └── src/main/
│   │       ├── AndroidManifest.xml
│   │       └── kotlin/.../       # MainActivity, NativeBridge
│   ├── build.gradle.kts
│   ├── settings.gradle.kts
│   └── gradle/wrapper/
├── ios/
│   └── Runner/
│       ├── AppDelegate.swift
│       ├── SceneDelegate.swift
│       ├── NativeBridge.swift
│       └── ...
├── test/
│   └── widget_test.dart
├── scripts/                      # 模擬器啟動/等待（開發輔助）
├── docs/
│   └── SDD.md                    # 本文件
├── pubspec.yaml
├── README.md
└── analysis_options.yaml
```

建置產物目錄：Android 根 `build.gradle.kts` 將 `build` 目錄重新導向至專案根下的 `build/`（`../../build`），與 Flutter 預設輸出集中。

---

## 7. 關鍵類別與介面設計

### 7.1 `PlatformBridge`（Dart）

- **型別**：`class PlatformBridge`（私有建構子，僅靜態成員）
- **公開 API**：
  - `Future<String> getPlatformVersion()`
  - `Future<int> addNumbers(int a, int b)`
  - `Future<void> startNativeTicker()` / `stopNativeTicker()`
  - `void setNativeEventHandler(NativeEventHandler? handler)`
- **設計意圖**：隱藏 `MethodChannel` 細節，供 UI 或其他 Dart 模組依賴穩定介面。

### 7.2 `NativeBridge`（Kotlin / Swift）

對稱設計，核心方法：

| 方法 | 可見性 | 說明 |
|------|--------|------|
| `attach()` | public | 註冊 `setMethodCallHandler` |
| `detach()` | public | 停止 ticker、清除 handler |
| `handleGetPlatformVersion()` | private | 平台版本字串 |
| `handleAddNumbers()` | private | 解析參數並相加 |
| `startTicker()` / `stopTicker()` | private | 計時器狀態管理 |
| `fireTick()` | private | 遞增 count 並 `invokeMethod("onNativeTick", ...)` |

### 7.3 `MainActivity`（Android）

```kotlin
override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    nativeBridge = NativeBridge(flutterEngine.dartExecutor.binaryMessenger).also { it.attach() }
}
```

於 Engine 設定階段掛載，符合 Flutter Embedding v2 建議。

### 7.4 `AppDelegate` / `SceneDelegate`（iOS）

- `AppDelegate` 提供 `attachNativeBridge(binaryMessenger:)` / `detachNativeBridge()`，並在 `didFinishLaunching` 若 `window?.rootViewController` 為 `FlutterViewController` 時掛載。
- `SceneDelegate` 在 `scene(_:willConnectTo:)` 再次呼叫 `attachNativeBridge`，以支援 Scene-based 生命週期；`sceneDidDisconnect` 卸載。

> **注意**：根目錄 `README.md` 提及 `didInitializeImplicitFlutterEngine`，但實際程式碼採用 `application:didFinishLaunchingWithOptions:` 與 `SceneDelegate`，以本 SDD 與原始碼為準。

---

## 8. 建置與部署

### 8.1 前置需求

- Flutter SDK（stable channel，需與 `local.properties` 中 `flutter.sdk` 一致）
- Android：Android SDK、JDK 17、模擬器或實機
- iOS：macOS、Xcode、 CocoaPods（若專案依賴需要）

### 8.2 建置與執行

```bash
# Android
flutter run -d android

# iOS（需 macOS + Xcode）
flutter run -d ios
```

其他常用指令：

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk    # Android release APK
flutter build ios    # iOS（需簽署設定）
```

### 8.3 Android 簽署

`android/app/build.gradle.kts` 的 `release` build type 目前使用 **debug 簽署**（`signingConfigs.getByName("debug")`），僅適合本機示範，**不適用於正式上架**。

### 8.4 開發輔助腳本

| 腳本 | 用途 |
|------|------|
| `scripts/start-emulator.sh` | 啟動指定 AVD（預設 `Pixel_3a_API_34_extension_level_7_arm64-v8a`） |
| `scripts/start-emulator-bg.sh` | 背景啟動模擬器 |
| `scripts/wait-for-emulator.sh` | 等待模擬器 `sys.boot_completed=1` |

腳本內路徑（如 `ANDROID_HOME`、`flutter` bin）為開發者本機設定範例，CI 環境需自行調整。

### 8.5 IDE 設定

`.vscode/settings.json` 記錄本機 `dart.flutterSdkPath`、`ANDROID_HOME` 等環境變數，屬個人化設定，非執行期必要條件。

---

## 9. 相依性與版本

### 9.1 Dart / Flutter（`pubspec.yaml`）

| 套件 | 類型 | 版本約束 |
|------|------|----------|
| `flutter` | SDK | — |
| `cupertino_icons` | direct | `^1.0.8` |
| `flutter_test` | dev | SDK |
| `flutter_lints` | dev | `^4.0.0` |

鎖定版本見 `pubspec.lock`（例如 `cupertino_icons 1.0.9`、`flutter_lints 4.0.0`）。

### 9.2 Android Gradle

| 元件 | 版本 |
|------|------|
| Android Gradle Plugin | 8.7.0 |
| Kotlin Android Plugin | 2.1.0 |
| Flutter Gradle Plugin | 透過 `includeBuild` 載入（`dev.flutter.flutter-gradle-plugin`） |
| Gradle Wrapper | 8.10.2 |

### 9.3 應用識別

| 平台 | 識別碼 |
|------|--------|
| Android `applicationId` | `com.example.android_flutter_sample` |
| Android `namespace` | `com.example.android_flutter_sample` |
| iOS Bundle | 由 Xcode `PRODUCT_BUNDLE_IDENTIFIER` 決定（`Info.plist` 使用 `$(PRODUCT_BUNDLE_IDENTIFIER)`） |

---

## 10. 錯誤處理與邊界情況

### 10.1 Dart 層

| 情境 | 處理方式 |
|------|----------|
| `invokeMethod` 拋出 `PlatformException` | `_runNativeCall` 捕捉並顯示 `SnackBar` |
| `getPlatformVersion` 回傳 null | `PlatformBridge` 回傳 `'unknown'` |
| `addNumbers` 回傳 null | 回傳 `0` |
| Widget 已 dispose | `mounted` 檢查後略過 `setState` |
| 並發按鈕點擊 | `_busy` 期間停用按鈕並忽略新請求 |

### 10.2 原生層

| 情境 | 處理方式 |
|------|----------|
| 未知 method | `notImplemented` / `FlutterMethodNotImplemented` |
| `addNumbers` 參數缺失或型別錯誤 | `a`、`b` 預設為 `0` |
| 重複 `startNativeTicker` | 若已在執行，直接 return |
| `detach` / `stopNativeTicker` | 清除 handler 與排程，避免洩漏 |

### 10.3 生命週期

| 情境 | 行為 |
|------|------|
| Android Engine 銷毀 | `cleanUpFlutterEngine` → `detach()` 停止 ticker |
| iOS Scene 斷開 | `detachNativeBridge()` |
| iOS App 終止 | `applicationWillTerminate` 亦呼叫 `detachNativeBridge()` |

### 10.4 平台識別

`main.dart` 的 `_nativeLanguageLabel` 依 `defaultTargetPlatform` 顯示 Kotlin / Swift；非 Android/iOS 平台顯示「原生」。

---

## 11. 測試策略

### 11.1 現有測試

| 類型 | 位置 | 內容 |
|------|------|------|
| Widget 測試 | `test/widget_test.dart` | 驗證 `NativeFlutterSampleApp` 啟動後標題含 `↔ Flutter 範例` |
| iOS 單元測試 | `ios/RunnerTests/RunnerTests.swift` | 空白範本 `testExample()`，未覆蓋 `NativeBridge` |

### 11.2 建議測試方向（尚未實作）

- **整合測試**：使用 `IntegrationTestWidgetsFlutterBinding` 搭配模擬器驗證 MethodChannel 端到端（需 mock 或真機）。
- **原生單元測試**：對 `handleAddNumbers`、ticker 狀態機分別在 JVM / XCTest 測試。
- **靜態分析**：CI 執行 `flutter analyze` 與 `flutter test`。

### 11.3 手動測試檢查清單

1. 啟動 App，確認 AppBar 顯示正確平台標籤（Kotlin / Swift）。
2. 點擊「getPlatformVersion」，確認顯示 `Android x` 或 `iOS x`。
3. 點擊「addNumbers」，確認顯示 `17 + 25 = 42`。
4. 啟動 ticker，確認每秒更新「原生推送事件」；停止後不再更新。
5. 快速連續點擊按鈕，確認 `_busy` 防止重入。

---

## 12. 未來擴充與已知限制

### 12.1 已知限制

| 限制 | 說明 |
|------|------|
| 示範性質 | 僅展示 MethodChannel，無生產級錯誤碼、日誌、遙測 |
| Release 簽署 | Android release 使用 debug keystore |
| README 與程式碼差異 | README 記載 iOS 掛載點為 `didInitializeImplicitFlutterEngine`，實際為 `AppDelegate` + `SceneDelegate` |
| iOS 雙路徑掛載 | `AppDelegate` 與 `SceneDelegate` 皆可能觸發 attach，依賴 `nativeBridge == nil` 防重複；極端生命週期順序需實機驗證 |
| 無原生測試 | `NativeBridge` 邏輯未自動化測試 |
| SDK 版本未釘選於 repo | Android API level 隨本機 Flutter SDK 變動 |

### 12.2 建議擴充方向

- 改用 **Pigeon** 產生型別安全的平台介面，降低方法名稱拼寫錯誤風險。
- 將 `NativeBridge` 抽成 Flutter Plugin package，供多專案重用。
- 新增 **EventChannel** 或 **BasicMessageChannel** 示範串流/高頻資料。
- 補齊 CI（`flutter test`、`analyze`、Android/iOS 建置）。
- 正式 Release 簽署與 ProGuard/R8 規則（若擴充原生 API）。

---

## 13. 參考文件

| 文件 | 路徑 |
|------|------|
| 專案 README | `README.md` |
| MethodChannel 官方文件 | [Platform channels](https://docs.flutter.dev/platform-integration/platform-channels) |
| Flutter Android 嵌入 | [Android embedding](https://docs.flutter.dev/platform-integration/android/platform-views) |
| Kiro / Spec 工作流 | 專案根 `AGENTS.md`（本 repo 目前無 `.kiro/specs/` 或 steering 檔案） |

---

## 修訂紀錄

| 版本 | 日期 | 說明 |
|------|------|------|
| 1.0.0 | 2026-05-18 | 初版：依現有程式碼撰寫完整 SDD |
