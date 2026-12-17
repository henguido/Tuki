#!/usr/bin/env bash
# Solo se ejecuta en un emulador desechable, nunca en dispositivos del usuario.
set -euo pipefail
case "$(adb get-serialno)" in
  emulator-*) ;;
  *) echo "Expected an Android emulator" >&2; exit 1 ;;
esac
id=dev.tukiapp.tuki_little_adventures.qa.probe
activity=dev.tukiapp.tuki_little_adventures.MainActivity
adb shell getprop ro.build.version.sdk
for phase in seed verify; do
  if [ "$phase" = seed ]; then
    number=1
    adb install --no-incremental build/qa/TUKI-QA-probe-1.apk
  else
    number=2
    adb install -r --no-incremental build/qa/TUKI-QA-probe-2.apk
  fi
  adb shell dumpsys package "$id" > "$RUNNER_TEMP/tuki-package.txt"
  grep -F "versionCode=$number " "$RUNNER_TEMP/tuki-package.txt"
  adb logcat -c
  adb shell am start -W -n "$id/$activity"
  for _ in $(seq 1 50); do
    adb logcat -d -s flutter:I AndroidRuntime:E > "$RUNNER_TEMP/tuki-log.txt"
    if grep -F "TUKI_UPGRADE_OK_$phase" "$RUNNER_TEMP/tuki-log.txt"; then break; fi
    sleep 1
  done
  if ! grep -qF "TUKI_UPGRADE_OK_$phase" "$RUNNER_TEMP/tuki-log.txt"; then
    tail -n 60 "$RUNNER_TEMP/tuki-log.txt"
    exit 1
  fi
  adb shell pidof "$id"
  adb shell am force-stop "$id"
done
