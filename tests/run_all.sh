#!/bin/bash
# Runs every physics scenario headless, a few at a time, faster than real time.
#   tests/run_all.sh [scenario ...]     GODOT=/path/to/godot JOBS=4
#   QUALITY=0 HZ=90 tests/run_all.sh     same tests at the phone browser rate
cd "$(dirname "$0")/.." || exit 2
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
JOBS="${JOBS:-4}"
export HZ="${HZ:-120}" QUALITY="${QUALITY:-1}"
ALL="momentum stand push walk arm_tracking strikes guard_block knockdown fall_recover repeated_hits chaos quality touch desktop sparring solid reach dodge swipe guided counter free_aim career bodies follow loading gestures crosstalk kicks saves ladder ladder_more ladder_last ladder_hard gladiators gladiators_more gladiators_deep gladiators_last tempers training falls walls fairness wits roles roles_more arms honours flesh manners giants career_road weights corner_trap"
OUT="$(mktemp -d)"
# A script error would leave every process hanging, so check that things load first.
CHECK="$(perl -e 'alarm 10; exec @ARGV' "$GODOT" --headless --path . res://tests/test_runner.tscn -- none 2>&1)"
if ! grep -q "^Unknown scenario" <<< "$CHECK"; then
  echo "Scripts do not load:"; grep -A1 "SCRIPT ERROR" <<< "$CHECK"; exit 2
fi
printf '%s\n' ${@:-$ALL} | xargs -P "$JOBS" -I{} sh -c \
  'perl -e "alarm 150; exec @ARGV" "$0" --headless --resolution 1280x720 --fixed-fps $HZ --path . res://tests/test_runner.tscn -- {} $QUALITY > "$1/{}.log" 2>&1' "$GODOT" "$OUT"
FAILED=0
for s in ${@:-$ALL}; do
  if grep -q "^PASS $s" "$OUT/$s.log" && ! grep -q "SCRIPT ERROR" "$OUT/$s.log"; then
    [ -n "$VERBOSE" ] && grep -vE "^Godot|^$" "$OUT/$s.log" || echo "PASS $s"
  else
    FAILED=1
    echo "---- $s"; grep -vE "^Godot|^$" "$OUT/$s.log"
    grep -qE "^(PASS|FAIL) $s" "$OUT/$s.log" || echo "FAIL $s (crashed or timed out)"
  fi
done
rm -rf "$OUT"
exit $FAILED
