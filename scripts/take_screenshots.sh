#!/bin/zsh
# 스토어 스크린샷 원본을 찍는다. 다른 무거운 일과 겹치지 않게 잠금을 잡고 부른다:
#   ~/.claude/locks/heavy.sh zsh scripts/take_screenshots.sh <앱 경로> <iphone|ipad> <시뮬레이터 UDID>
set -e
APP=$1 KIND=$2 ID=$3
OUT=${0:a:h:h}/docs/screenshots/raw/$KIND
BUNDLE=com.devkoan.TimeExchange
xcrun simctl bootstatus $ID -b >/dev/null
xcrun simctl status_bar $ID override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl ui $ID appearance light
xcrun simctl install $ID "$APP"
for lang in ko en; do
  mkdir -p $OUT/$lang
  for scene in result ask trend week; do
    region=${${lang/ko/ko_KR}/#en/en_US}
    xcrun simctl launch --terminate-running-process $ID $BUNDLE -shot $scene -hasStarted YES -AppleLanguages "($lang)" -AppleLocale $region >/dev/null
    sleep 3
    xcrun simctl io $ID screenshot $OUT/$lang/$scene.png 2>/dev/null
    echo "── $KIND $lang $scene"
  done
done
xcrun simctl shutdown $ID
