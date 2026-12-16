#!/usr/bin/env bash
set -euo pipefail
export MSYS_NO_PATHCONV=1

APP_ID=com.filloft.gongbook
PORT="${VERIFY_PORT:-5580}"
AVD="${VERIFY_AVD:-Medium_Phone_API_36.1}"

root="$(cd "$(dirname "$0")/../../.." && pwd)"
evidence_root="$root/verification/evidence"
instance="$evidence_root/.instance"
apk="$root/build/app/outputs/flutter-apk/app-debug.apk"

die() { echo "drive: $*" >&2; exit 1; }

sdk_dir() {
  local sdk="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
  if [[ -z "$sdk" ]]; then
    for candidate in "$HOME/Library/Android/sdk" "$HOME/Library/Android/Sdk" "${LOCALAPPDATA:-}/Android/Sdk"; do
      [[ -d "$candidate" ]] && { sdk="$candidate"; break; }
    done
  fi
  [[ -n "$sdk" ]] || die "Android SDK not found: set ANDROID_SDK_ROOT"
  echo "$sdk"
}

tool() {
  local sdk name="$1" sub="$2"
  sdk="$(sdk_dir)"
  for path in "$sdk/$sub/$name" "$sdk/$sub/$name.exe"; do
    [[ -x "$path" ]] && { echo "$path"; return; }
  done
  command -v "$name" || die "$name not found"
}

ADB="$(tool adb platform-tools)"

field() { [[ -f "$instance" ]] && sed -n "s/^$1=//p" "$instance"; }

serial() {
  local s
  s="$(field serial)"
  [[ -n "$s" ]] || die "no instance: run launch first"
  echo "$s"
}

run_dir() {
  local d
  d="$(field run)"
  [[ -n "$d" ]] || die "no instance: run launch first"
  echo "$d"
}

adb_s() { "$ADB" -s "$(serial)" "$@"; }

dump_xml() { adb_s exec-out uiautomator dump /dev/tty 2>/dev/null | sed 's/UI hierchary dumped to.*//'; }

nodes() {
  dump_xml | perl -ne 'while (/<node ([^>]*)>/g) { my $a = $1; my ($t) = $a =~ /\btext="([^"]*)"/; my ($d) = $a =~ /content-desc="([^"]*)"/; my ($h) = $a =~ /\bhint="([^"]*)"/; my ($x1,$y1,$x2,$y2) = $a =~ /bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"/; my $l = ($a =~ /EditText/ && length $h) ? "[field] $h" . (length $t ? " = $t" : "") : length($d) ? $d : $t; next unless length $l; $l =~ s/&#10;/ | /g; $l =~ s/&amp;/&/g; $l =~ s/&quot;/"/g; printf "%d %d\t%s\n", ($x1+$x2)/2, ($y1+$y2)/2, $l; }'
}

center_of() {
  local pattern="$1" match
  match="$(nodes | P="$pattern" awk -F'\t' '$2 ~ ENVIRON["P"] { print $1; exit }')"
  [[ -n "$match" ]] || return 1
  echo "$match"
}

wait_for() {
  local pattern="$1" seconds="${2:-30}" i
  for ((i = 0; i < seconds; i++)); do
    center_of "$pattern" >/dev/null && return 0
    sleep 1
  done
  return 1
}

cmd_launch() {
  mkdir -p "$evidence_root"
  if [[ -f "$instance" ]]; then
    local old
    old="$(field serial)"
    "$ADB" devices | grep -q "^$old[[:space:]]*device" && die "instance $old is still running: run cleanup first"
    rm -f "$instance"
  fi
  local s="emulator-$PORT"
  "$ADB" devices | grep -q "^$s" && die "$s is already in use by someone else: set VERIFY_PORT to a free even port"
  local run="$evidence_root/$(date +%Y%m%d-%H%M%S)"
  mkdir -p "$run"
  local emulator
  emulator="$(tool emulator emulator)"
  nohup "$emulator" -avd "$AVD" -port "$PORT" -read-only -no-snapshot-save -no-boot-anim -no-audio >"$run/emulator.log" 2>&1 &
  local pid=$!
  printf 'serial=%s\npid=%s\nrun=%s\n' "$s" "$pid" "$run" >"$instance"
  local i
  for ((i = 0; i < 180; i++)); do
    [[ "$("$ADB" -s "$s" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]] && break
    kill -0 "$pid" 2>/dev/null || die "emulator exited: see $run/emulator.log"
    sleep 2
  done
  [[ "$("$ADB" -s "$s" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == 1 ]] || die "emulator did not boot in 6 minutes"
  if [[ "${VERIFY_SKIP_BUILD:-0}" != 1 ]]; then
    (cd "$root" && make apk >"$run/build.log" 2>&1) || die "build failed: see $run/build.log"
  fi
  [[ -f "$apk" ]] || die "no APK at $apk"
  "$ADB" -s "$s" install -r "$apk" >"$run/install.log" 2>&1 || die "install failed: see $run/install.log"
  "$ADB" -s "$s" shell pm clear "$APP_ID" >/dev/null
  "$ADB" -s "$s" shell am start -W -n "$APP_ID/.MainActivity" >/dev/null
  wait_for '^Not now$' 60 || die "the notifications sheet never appeared: see cmd_doctor"
  if [[ "${VERIFY_KEEP_ASK:-0}" == 1 ]]; then
    echo "ready: $s, notifications sheet open, evidence in $run"
    return
  fi
  cmd_tap '^Not now$'
  wait_for '^Main, bought pile$' 60 || die "the pile never appeared: see cmd_doctor"
  wait_for 'books? waiting|Nothing waiting' 30 || die "the pile never loaded"
  echo "ready: $s, evidence in $run"
}

cmd_doctor() {
  local s ok=1
  s="$(serial)"
  echo "instance: $s (pid $(field pid)), evidence in $(run_dir)"
  "$ADB" devices | grep -q "^$s[[:space:]]*device" && echo "ok   adb sees $s" || { echo "FAIL adb does not see $s"; ok=0; }
  kill -0 "$(field pid)" 2>/dev/null && echo "ok   emulator process is ours and alive" || { echo "FAIL emulator process $(field pid) is gone"; ok=0; }
  local installed
  installed="$(adb_s shell dumpsys package "$APP_ID" | sed -n 's/.*lastUpdateTime=//p' | head -1 | tr -d '\r')"
  [[ -n "$installed" ]] && echo "ok   app installed, last update $installed (APK built $(date -r "$apk" '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo unknown))" || { echo "FAIL app not installed"; ok=0; }
  adb_s shell dumpsys activity activities | grep -q "topResumedActivity=.*$APP_ID" && echo "ok   app is in the foreground" || { echo "FAIL app is not in the foreground"; ok=0; }
  local locale
  locale="$(adb_s shell getprop persist.sys.locale | tr -d '\r')"
  [[ -z "$locale" || "$locale" == en* ]] && echo "ok   locale ${locale:-en-US (default)}" || { echo "FAIL locale is $locale: labels in this skill are English"; ok=0; }
  [[ "$(nodes | wc -l)" -gt 0 ]] && echo "ok   Flutter semantics visible ($(nodes | wc -l | tr -d ' ') labelled nodes)" || { echo "FAIL no labelled nodes in the UI dump"; ok=0; }
  ((ok)) || exit 1
}

cmd_labels() { nodes; }

cmd_tap() {
  local c
  c="$(center_of "$1")" || die "no node matches /$1/"
  adb_s shell input tap $c
}

cmd_long_drag() {
  local from to steps=12 i
  from="$(center_of "$1")" || die "no node matches /$1/"
  to="$(center_of "$2")" || die "no node matches /$2/"
  read -r x1 y1 <<<"$from"
  read -r x2 y2 <<<"$to"
  adb_s shell input motionevent DOWN "$x1" "$y1"
  sleep 0.7
  for ((i = 1; i <= steps; i++)); do
    adb_s shell input motionevent MOVE $((x1 + (x2 - x1) * i / steps)) $((y1 + (y2 - y1) * i / steps))
  done
  sleep 0.2
  adb_s shell input motionevent UP "$x2" "$y2"
}

field_text() {
  dump_xml | P="$1" perl -ne 'my $p = $ENV{P}; while (/<node ([^>]*)>/g) { my $a = $1; next unless $a =~ /EditText/; my ($h) = $a =~ /\bhint="([^"]*)"/; next unless $h =~ /$p/; my ($t) = $a =~ /\btext="([^"]*)"/; print $t; exit }'
}

cmd_type() {
  local pattern="${1#^}" text="$2" c i w h
  pattern="${pattern%\$}"
  c="$(center_of "^\\[field\\] $pattern( = |\$)")" || die "no text field with hint /$pattern/"
  for ((i = 0; i < 2; i++)); do
    adb_s shell input tap $c
    sleep 1
    adb_s shell input keyevent KEYCODE_MOVE_END
    adb_s shell input keyevent $(printf "KEYCODE_DEL %.0s" {1..40})
    adb_s shell input text "${text// /%s}"
    sleep 1
    [[ "$(field_text "$pattern")" == "$text" ]] && return 0
    read -r w h < <(adb_s shell wm size | sed -n 's/.*: \([0-9]*\)x\([0-9]*\).*/\1 \2/p' | tail -1)
    adb_s shell input tap $((w * 56 / 100)) $((h * 95 / 100))
    sleep 1
  done
  die "could not type into /$pattern/: field reads '$(field_text "$pattern")'"
}

cmd_swipe() { adb_s shell input swipe "$@"; }

keyboard_shown() { adb_s shell dumpsys input_method | grep -q "mInputShown=true"; }

cmd_hide_keyboard() {
  local i
  keyboard_shown || return 0
  adb_s shell input keyevent KEYCODE_BACK
  for ((i = 0; i < 10; i++)); do
    keyboard_shown || return 0
    sleep 0.5
  done
  die "the keyboard is still showing"
}

cmd_back() { adb_s shell input keyevent KEYCODE_BACK; }

cmd_wait() { wait_for "$1" "${2:-15}" || die "nothing matched /$1/ within ${2:-15}s"; }

cmd_shot() {
  local out
  out="$(run_dir)/$1.png"
  adb_s exec-out screencap -p >"$out"
  dump_xml >"$(run_dir)/$1.xml"
  echo "$out"
}

cmd_db() {
  local dir file sqlite
  dir="$(run_dir)/db-$(date +%H%M%S)"
  mkdir -p "$dir"
  for file in book_shelved.sqlite book_shelved.sqlite-wal book_shelved.sqlite-shm book_shelved.sqlite-journal; do
    if adb_s exec-out run-as "$APP_ID" ls "app_flutter/$file" >/dev/null 2>&1; then
      adb_s exec-out run-as "$APP_ID" cat "app_flutter/$file" >"$dir/$file"
    fi
  done
  sqlite="$(tool sqlite3 platform-tools 2>/dev/null || command -v sqlite3 || true)"
  [[ -n "$sqlite" ]] || die "no sqlite3: the copy is in $dir"
  "$sqlite" -header -column "$dir/book_shelved.sqlite" "$1" | tee "$dir/query.txt"
}

cmd_cleanup() {
  [[ -f "$instance" ]] || { echo "nothing to clean up"; return; }
  local s pid run
  s="$(field serial)"
  pid="$(field pid)"
  run="$(field run)"
  "$ADB" -s "$s" shell am force-stop "$APP_ID" >/dev/null 2>&1 || true
  "$ADB" -s "$s" emu kill >/dev/null 2>&1 || true
  local i
  for ((i = 0; i < 30; i++)); do
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  kill -0 "$pid" 2>/dev/null && kill "$pid"
  for ((i = 0; i < 15; i++)); do
    "$ADB" devices | grep -q "^$s[[:space:]]" || break
    sleep 1
  done
  rm -f "$instance"
  echo "stopped $s (pid $pid). Evidence kept in $run"
  ls "$run"
}

case "${1:-}" in
  launch) cmd_launch ;;
  doctor) cmd_doctor ;;
  labels) cmd_labels ;;
  tap) cmd_tap "$2" ;;
  long-drag) cmd_long_drag "$2" "$3" ;;
  type) cmd_type "$2" "$3" ;;
  swipe) shift; cmd_swipe "$@" ;;
  back) cmd_back ;;
  hide-keyboard) cmd_hide_keyboard ;;
  wait) cmd_wait "$2" "${3:-15}" ;;
  shot) cmd_shot "$2" ;;
  db) cmd_db "$2" ;;
  cleanup) cmd_cleanup ;;
  *) die "usage: drive.sh launch|doctor|labels|tap <regex>|long-drag <from> <to>|type <hint regex> <text>|swipe x1 y1 x2 y2 [ms]|back|hide-keyboard|wait <regex> [s]|shot <name>|db <sql>|cleanup" ;;
esac
