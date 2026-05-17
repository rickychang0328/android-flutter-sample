#!/usr/bin/env bash
set -euo pipefail

AVD_NAME="${1:-Pixel_3a_API_34_extension_level_7_arm64-v8a}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$HOME/development/flutter/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"

if ! command -v emulator >/dev/null; then
  echo "找不到 emulator，請確認 Android SDK 已安裝於 $ANDROID_HOME" >&2
  exit 1
fi

if adb devices 2>/dev/null | grep -q 'emulator-.*device'; then
  echo "模擬器已在執行："
  adb devices
  exit 0
fi

echo "啟動 AVD: $AVD_NAME"
# -gpu host：使用 Apple GPU（Metal），避免軟體渲染造成黑屏
# -no-snapshot-load：避免 GPU 模式變更後載入舊快照失敗
exec emulator -avd "$AVD_NAME" -gpu host -memory 1024 -no-boot-anim -no-snapshot-load
