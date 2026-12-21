#!/usr/bin/env bash
# Online smoke test (D-037): a headless game server and two headless app
# copies play a real match over UDP on this machine. Passes when both phones
# see the match end with the same winner.
#   tools/net/smoke_test.sh [path/to/godot]
set -u
GODOT="${1:-godot}"
PORT=7777
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --server --port=$PORT > "$LOG/server.log" 2>&1 &
SERVER=$!
sleep 3
"$GODOT" --headless --path . -- --net-bot --name=ANA --fighter=rammer --quit-after=150 > "$LOG/a.log" 2>&1 &
A=$!
"$GODOT" --headless --path . -- --net-bot --name=BEN --fighter=boom --quit-after=150 > "$LOG/b.log" 2>&1 &
B=$!
wait $A; RA=$?
wait $B; RB=$?
kill $SERVER 2>/dev/null
echo "--- server"; grep "\[server\]" "$LOG/server.log"
echo "--- phones"; grep -h "\[net-bot\]" "$LOG/a.log" "$LOG/b.log"
if grep -h "SCRIPT ERROR" "$LOG"/*.log; then
  echo "FAIL: script errors"; exit 1
fi
WA=$(grep -o "winner=[^ ]*" "$LOG/a.log")
WB=$(grep -o "winner=[^ ]*" "$LOG/b.log")
if [ $RA -ne 0 ] || [ $RB -ne 0 ] || [ -z "$WA" ] || [ "$WA" != "$WB" ]; then
  echo "FAIL: exit codes $RA/$RB, results '$WA' vs '$WB'"; exit 1
fi
grep -q "quick match .*: 2 players" "$LOG/server.log" || { echo "FAIL: the two phones were not matched together"; exit 1; }
echo "PASS: both phones saw $WA"
