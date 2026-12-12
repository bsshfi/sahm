#!/bin/bash
# يثبّت نسخة العرض على المحاكي، والتطبيق يتنقّل لحاله ويكتب «SAHMSHOT اسم» في السجل، فنصوّر عندها
set -x
mkdir -p shots
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed | tr -d '\r')" = "1" ]; do sleep 3; done
sleep 40
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell am broadcast -a android.intent.action.CLOSE_SYSTEM_DIALOGS
adb shell cmd alarm set-timezone Asia/Riyadh || true
adb shell wm density 440
adb shell settings put system font_scale 1.0
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell pm grant com.wamdarc.sahm android.permission.ACCESS_FINE_LOCATION || true
adb shell pm grant com.wamdarc.sahm android.permission.ACCESS_COARSE_LOCATION || true
adb emu geo fix 46.6753 24.7136 || true
adb logcat -c
adb shell am start -n com.wamdarc.sahm/.MainActivity
seen=""
for i in $(seq 1 420); do
  sleep 1
  for n in $(adb logcat -d -s flutter | grep -o 'SAHMSHOT [a-z0-9_-]*' | awk '{print $2}'); do
    case " $seen " in *" $n "*) continue;; esac
    seen="$seen $n"
    [ "$n" = "done" ] && break 2
    adb exec-out screencap -p > "shots/$n.png"
  done
done
echo "captured:$seen"
adb logcat -d -s flutter AndroidRuntime > shots/flutter-log.txt || true
