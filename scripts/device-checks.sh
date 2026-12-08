#!/usr/bin/env bash
# Device checks for Blink's background service: does it survive what phones
# do to background apps, and does it say so when it cannot?
#
# Needs: adb, one device or emulator (set ANDROID_SERIAL if several), Blink
# installed and onboarded, the screen unlocked. Each check prints PASS/FAIL
# and puts the phone's settings back. See docs/testing.md for what each
# check means and the results from the reference phones.
#
# Usage: scripts/device-checks.sh [status|recents|clean|restricted|crash|all]
set -uo pipefail

PKG=com.devzshx.blink
ACT=$PKG/.MainActivity

services() { adb shell dumpsys activity services "$PKG" | grep -c ServiceRecord; }
pid() { adb shell pidof "$PKG" | tr -d '\r'; }
stopped_notice() {
  # The "Blink stopped" notice is notification id 4 (Notifier.STOPPED_ID).
  adb shell dumpsys notification --noredact |
    grep -A40 "pkg=$PKG.*id=4 " | grep -m1 -o 'android.text=String ([^)]*)' || true
}
pass() { echo "PASS  $*"; }
fail() { echo "FAIL  $*"; FAILED=1; }
FAILED=0

open_blink() {
  adb shell am start -n "$ACT" >/dev/null 2>&1
  sleep 5
}

# Taps the first on-screen element whose text or content-desc is $1.
tap_text() {
  adb shell uiautomator dump /sdcard/blink-ui.xml >/dev/null
  local b
  b=$(adb shell cat /sdcard/blink-ui.xml |
    grep -o "\(text\|content-desc\)=\"$1\"[^>]*bounds=\"[^\"]*\"" | head -1 |
    grep -o '\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]' | tr '][,' '  ' |
    awk '{print int(($1+$3)/2), int(($2+$4)/2)}')
  [ -n "$b" ] || return 1
  # shellcheck disable=SC2086
  adb shell input tap $b
}

check_status() {
  echo "pid=$(pid) services=$(services)"
  adb shell dumpsys deviceidle whitelist | grep -q "$PKG" &&
    echo "battery: unrestricted (power allowlist)" || echo "battery: optimised"
  echo "standby bucket: $(adb shell am get-standby-bucket $PKG | tr -d '\r')"
  echo "run in background: $(adb shell cmd appops get $PKG RUN_ANY_IN_BACKGROUND | tr -d '\r')"
}

# Recents > Close all must not stop a foreground service.
check_recents() {
  open_blink
  local before; before=$(pid)
  adb shell input keyevent KEYCODE_APP_SWITCH
  sleep 2
  tap_text "Close all" || tap_text "Clear all" || { fail "recents: no Close all button"; return; }
  sleep 30
  if [ "$(services)" -ge 1 ] && [ "$(pid)" = "$before" ]; then
    pass "recents: service alive 30 s after Close all"
  else
    fail "recents: service gone after Close all (pid $before -> $(pid))"
  fi
}

# Samsung Device care > Memory > Clean now. Opens the page; the tap on
# "Clean now" is attempted by text, as the label carries the size freed.
check_clean() {
  open_blink
  local before; before=$(pid)
  adb shell input keyevent HOME
  adb shell am start -a com.samsung.android.sm.ACTION_DASHBOARD >/dev/null 2>&1 ||
    { echo "SKIP  clean: not a Samsung phone"; return; }
  sleep 3
  tap_text "Memory" || { fail "clean: no Memory entry"; return; }
  sleep 2
  adb shell uiautomator dump /sdcard/blink-ui.xml >/dev/null
  local b
  b=$(adb shell cat /sdcard/blink-ui.xml | grep -o 'text="Clean now[^"]*"[^>]*bounds="[^"]*"' |
    head -1 | grep -o '\[[0-9]*,[0-9]*\]\[[0-9]*,[0-9]*\]' | tr '][,' '  ' |
    awk '{print int(($1+$3)/2), int(($2+$4)/2)}')
  [ -n "$b" ] || { fail "clean: no Clean now button"; return; }
  # shellcheck disable=SC2086
  adb shell input tap $b
  sleep 30
  if [ "$(services)" -ge 1 ] && [ "$(pid)" = "$before" ]; then
    pass "clean: service alive 30 s after Clean now"
  else
    fail "clean: service gone after Clean now"
  fi
  adb shell input keyevent HOME
}

# A crash restarts the service (START_STICKY) within seconds.
check_crash() {
  open_blink
  adb shell input keyevent HOME
  adb logcat -c
  adb shell am crash "$PKG" >/dev/null 2>&1
  sleep 8
  if [ "$(services)" -ge 1 ]; then
    pass "crash: service restarted"
  else
    fail "crash: service not restarted"
  fi
}

# Battery use Restricted (Samsung "deep sleeping"): Android refuses the
# foreground start from the background. Blink must stop cleanly and post
# "Blink stopped" saying why, instead of dying silently.
check_restricted() {
  open_blink
  adb shell input keyevent HOME
  # let the app drop out of the foreground first, or Android still allows the start
  sleep 5
  adb shell am set-standby-bucket "$PKG" restricted
  adb shell cmd appops set "$PKG" RUN_ANY_IN_BACKGROUND ignore
  adb logcat -c
  adb shell am crash "$PKG" >/dev/null 2>&1
  sleep 8
  local notice; notice=$(stopped_notice)
  if [ "$(services)" = 0 ] && [ -n "$notice" ]; then
    pass "restricted: stopped with notice: $notice"
  else
    fail "restricted: services=$(services) notice='${notice}'"
  fi
  adb shell cmd appops set "$PKG" RUN_ANY_IN_BACKGROUND allow
  adb shell am set-standby-bucket "$PKG" active
  open_blink
  adb shell input keyevent HOME
}

case "${1:-all}" in
  status) check_status ;;
  recents) check_recents ;;
  clean) check_clean ;;
  crash) check_crash ;;
  restricted) check_restricted ;;
  all)
    check_status
    check_recents
    check_clean
    check_crash
    check_restricted
    ;;
  *) echo "Usage: $0 [status|recents|clean|restricted|crash|all]"; exit 2 ;;
esac
exit "$FAILED"
