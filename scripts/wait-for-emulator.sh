#!/usr/bin/env bash
set -euo pipefail

export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export PATH="$ANDROID_HOME/platform-tools:$PATH"

MAX_WAIT="${1:-180}"
INTERVAL=5
elapsed=0

while [ "$elapsed" -lt "$MAX_WAIT" ]; do
  if adb devices 2>/dev/null | grep -qE 'emulator-[0-9]+\s+device'; then
    boot=$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
    if [ "$boot" = "1" ]; then
      echo "模擬器已就緒"
      adb devices
      exit 0
    fi
  fi
  sleep "$INTERVAL"
  elapsed=$((elapsed + INTERVAL))
done

echo "等待模擬器開機逾時（${MAX_WAIT}s）" >&2
adb devices >&2 || true
exit 1
