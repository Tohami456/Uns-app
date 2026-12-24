#!/bin/bash
# يشغّل tool/ios_check.dart على محاكي آيفون وآيباد ويحفظ الصور والتقرير في $1.
set -euo pipefail
out="$(mkdir -p "$1" && cd "$1" && pwd)"
tool="$(cd "$(dirname "$0")" && pwd)"
id=app.ons.ons

flutter build ios --simulator --debug -t tool/ios_check.dart
app=build/ios/iphonesimulator/Runner.app
xcrun -sdk iphonesimulator swiftc -target "$(uname -m)-apple-ios15.0-simulator" \
  "$tool/ios_audio_probe.swift" -o "$out/../ios_audio_probe"

check() { # الاسم، نوع الجهاز
  local name="$1" dir="$out/$1" udid
  mkdir -p "$dir"
  udid="$(xcrun simctl list devices available -j | jq -r --arg t "$2" \
    '[.devices[][] | select(.name | test($t))][-1].udid')"
  echo "== $name: $(xcrun simctl list devices | grep "$udid")"
  xcrun simctl bootstatus "$udid" -b > /dev/null
  xcrun simctl install "$udid" "$app"
  applesimutils --byId "$udid" --bundle $id --setPermissions "notifications=YES"
  xcrun simctl privacy "$udid" grant location $id
  xcrun simctl location "$udid" set 24.7136,46.6753
  SIMCTL_CHILD_OUT="$dir" xcrun simctl launch "$udid" $id
  for _ in $(seq 1 900); do
    for r in "$dir"/*.request; do
      [ -e "$r" ] || continue
      xcrun simctl io "$udid" screenshot "${r%.request}.png" 2> /dev/null
      rm "$r"
    done
    if grep -q '^DONE' "$dir/report.txt" 2> /dev/null; then break; fi
    sleep 0.3
  done
  xcrun simctl spawn "$udid" "$out/../ios_audio_probe" "$PWD/ios/Runner/uns_bell.caf" \
    >> "$dir/report.txt" 2>&1 || true
  xcrun simctl shutdown "$udid"
  cat "$dir/report.txt"
  grep -q '^DONE' "$dir/report.txt"
}

check iphone '^iPhone [0-9]+ Pro$'
check ipad '^iPad Pro 11'
! grep -rE 'FAILED|FLUTTER ERROR' "$out" --include=report.txt
