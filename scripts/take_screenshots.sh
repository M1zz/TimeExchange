#!/bin/zsh
# 스토어 스크린샷 원본을 찍는다. 다른 무거운 일과 겹치지 않게 잠금을 잡고 부른다:
#   ~/.claude/locks/heavy.sh zsh scripts/take_screenshots.sh <앱 경로> <iphone|ipad>
# 상태 막대의 날짜까지 그 언어로 나오도록 시뮬레이터를 새로 만들어 쓰고, 끝나면 지운다.
set -e
APP=$1 KIND=$2
OUT=${0:a:h:h}/docs/screenshots/raw/$KIND
BUNDLE=com.devkoan.TimeExchange
typeset -A TYPE=(iphone iPhone-16-Pro-Max ipad iPad-Pro-13-inch-M5-12GB)
ID=$(xcrun simctl create "MyTime Shots $KIND" com.apple.CoreSimulator.SimDeviceType.$TYPE[$KIND])
trap 'xcrun simctl shutdown $ID 2>/dev/null; xcrun simctl delete $ID' EXIT
for lang in ko en; do
  region=${${lang/ko/ko_KR}/#en/en_US}
  xcrun simctl bootstatus $ID -b >/dev/null
  xcrun simctl spawn $ID defaults write -g AppleLanguages -array $lang
  xcrun simctl spawn $ID defaults write -g AppleLocale $region
  xcrun simctl shutdown $ID
  xcrun simctl bootstatus $ID -b >/dev/null
  xcrun simctl status_bar $ID override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
  xcrun simctl ui $ID appearance light
  xcrun simctl install $ID "$APP"
  mkdir -p $OUT/$lang
  for scene in result ask trend week; do
    rm -f $OUT/$lang/$scene.png
    xcrun simctl launch --terminate-running-process $ID $BUNDLE -shot $scene -hasStarted YES >/dev/null
    sleep 4
    xcrun simctl io $ID screenshot $OUT/$lang/$scene.png 2>/dev/null
    echo "── $KIND $lang $scene"
  done
done
