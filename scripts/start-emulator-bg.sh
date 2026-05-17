#!/usr/bin/env bash
set -euo pipefail

AVD_NAME="${1:-Pixel_3a_API_34_extension_level_7_arm64-v8a}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$HOME/development/flutter/bin:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$PATH"

if adb devices 2>/dev/null | grep -qE 'emulator-[0-9]+\s+device'; then
  echo "模擬器已在執行"
  exec "$SCRIPT_DIR/wait-for-emulator.sh" 60
fi

if ! command -v emulator >/dev/null; then
  echo "找不到 emulator，請確認 Android SDK 位於 $ANDROID_HOME" >&2
  exit 1
fi

echo "背景啟動 AVD: $AVD_NAME"
nohup emulator -avd "$AVD_NAME" -gpu host -memory 1024 -no-boot-anim -no-snapshot-load \
  > /tmp/android-emulator.log 2>&1 &
echo "日誌: /tmp/android-emulator.log"

exec "$SCRIPT_DIR/wait-for-emulator.sh" 180
