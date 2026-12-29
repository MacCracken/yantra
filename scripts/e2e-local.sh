#!/bin/bash
# scripts/e2e-local.sh — run yantra's live tests on one Linux machine, the way CI's e2e jobs do.
#
#   scripts/e2e-local.sh chromium | chromedriver | firefox | webkit | android   one of them
#   scripts/e2e-local.sh all                                                    all five, one after the other
#
# Each starts its own browser or driver on a free port of CI's (9222, 9515, 4444, 4723), runs the test file in
# tests/e2e/ and ends what it started. A port that something else holds is refused, never shared. Exit 1 when one fails.
#
# Needs (Arch): chromium firefox geckodriver webkitgtk-6.0 xorg-server-xvfb, and for Android jdk-openjdk, /dev/kvm,
# Appium with the uiautomator2 driver (npm install -g appium; appium driver install uiautomator2), and the Android SDK's
# emulator, platform-tools and one x86_64 google_apis system image with a virtual device named yantra-test
# (YANTRA_AVD names another one). The device is started read-only: a run leaves nothing in it.
# iOS and Safari need a Mac: see .github/workflows/ci.yml, e2e-ios and e2e-safari.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$HOME/.npm-global/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
W=$(mktemp -d "${TMPDIR:-/tmp}/yantra-e2e.XXXXXX") || exit 1
PIDS=()
# Each start is a process group of its own and is ended as one: xvfb-run does not end the driver and the Xvfb it started,
# and the driver would keep its port.
stop() {
  local p i
  for p in "${PIDS[@]}"; do kill -- "-$p" 2>/dev/null; done
  for p in "${PIDS[@]}"; do
    wait "$p" 2>/dev/null
    for i in $(seq 1 50); do kill -0 -- "-$p" 2>/dev/null || break; sleep 0.1; done
  done
  PIDS=()
}
trap 'stop; echo "logs: $W"' EXIT
trap 'exit 130' INT TERM

need() { local t; for t in "$@"; do command -v "$t" >/dev/null || { echo "$NAME: $t is not installed"; return 1; }; done; }
free_port() { ! (exec 3<>"/dev/tcp/127.0.0.1/$1") 2>/dev/null || { echo "$NAME: port $1 is in use"; return 1; }; }
up() { local i; for i in $(seq 1 "$2"); do curl -sf --max-time 2 "$1" >/dev/null 2>&1 && return 0; sleep 0.5; done; echo "$NAME: nothing answers at $1"; tail -n 20 "$W/$NAME.server"; return 1; }
start() { setsid "$@" >"$W/$NAME.server" 2>&1 & PIDS+=($!); }
# WebKitGTK takes an installed font for serif, sans-serif or monospace only when fontconfig's list for that word has its name. With Liberation
# and neither Noto nor DejaVu there is none in it: the text is drawn with a stand-in that has no height, a link is 0 pixels high, and
# WebKit and yantra both call it hidden, rightly. So this session gets a list that begins with the fonts fc-match finds.
webkit_fonts() {
  local g
  mkdir -p "$W/config/fontconfig" || return 1
  {
    echo '<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd"><fontconfig>'
    for g in serif sans-serif monospace; do
      echo "<alias><family>$g</family><prefer><family>$(fc-match -f '%{family[0]}' "$g")</family></prefer></alias>"
    done
    echo '</fontconfig>'
  } >"$W/config/fontconfig/fonts.conf"
}
run() {
  cyrius test --timeout 600 "tests/e2e/$1.tcyr" >"$W/$NAME.log" 2>&1
  local rc=$?
  echo "$NAME: rc=$rc $(grep -aE '[0-9]+ passed' "$W/$NAME.log" | tail -n 1)"
  [ "$rc" = 0 ] || grep -aE 'FAIL|error' "$W/$NAME.log" | head -n 20
  return "$rc"
}

one() {
  NAME=$1
  case $1 in
    chromium)
      need chromium && free_port 9222 || return 1
      start chromium --headless=new --disable-gpu --no-sandbox --disable-dev-shm-usage --user-data-dir="$W/chromium" \
        --remote-debugging-port=9222 about:blank
      up http://127.0.0.1:9222/json/version 60 && run chromium-smoke;;
    chromedriver)
      need chromium chromedriver && free_port 9515 || return 1
      start chromedriver --port=9515
      up http://127.0.0.1:9515/status 60 && run webdriver-smoke;;
    firefox)
      need firefox geckodriver && free_port 4444 || return 1
      start geckodriver --port=4444
      up http://127.0.0.1:4444/status 60 && run firefox-smoke;;
    webkit)
      need WebKitWebDriver xvfb-run fc-match && free_port 4444 && webkit_fonts || return 1
      start env XDG_CONFIG_HOME="$W/config" xvfb-run -a WebKitWebDriver --port=4444 --host=127.0.0.1
      up http://127.0.0.1:4444/status 60 && run webkit-smoke;;
    android)
      need emulator adb appium java && free_port 4723 || return 1
      local s=emulator-5570 i k
      NAME=emulator start emulator -avd "${YANTRA_AVD:-yantra-test}" -read-only -port 5570 -no-window -no-audio -no-boot-anim \
        -gpu swiftshader_indirect -no-snapshot
      for i in $(seq 1 150); do
        [ "$(adb -s "$s" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break
        kill -0 "${PIDS[-1]}" 2>/dev/null || { echo "android: the emulator ended"; tail -n 5 "$W/emulator.server"; return 1; }
        sleep 2
      done
      for k in window_animation_scale transition_animation_scale animator_duration_scale; do
        adb -s "$s" shell settings put global "$k" 0
      done
      start appium --port 4723 --log-level error
      up http://127.0.0.1:4723/status 120 && run android-appium-smoke
      local rc=$?
      adb -s "$s" emu kill >/dev/null 2>&1
      return "$rc";;
    *) echo "usage: scripts/e2e-local.sh chromium | chromedriver | firefox | webkit | android | all" >&2; exit 2;;
  esac
}

[ $# -eq 1 ] || { echo "usage: scripts/e2e-local.sh chromium | chromedriver | firefox | webkit | android | all" >&2; exit 2; }
list=$1
[ "$1" = all ] && list="chromium chromedriver firefox webkit android"
bad=0
for t in $list; do one "$t" || bad=1; stop; done
exit "$bad"
