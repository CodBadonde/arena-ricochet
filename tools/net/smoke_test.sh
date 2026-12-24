#!/usr/bin/env bash
# Online smoke test (D-037): a headless game server and two headless app
# copies play a real, encrypted match over UDP on this machine. Both go through
# lag_proxy.py (about 120 ms round trip, some loss), which also cuts the second
# phone off for 9 seconds mid-match (D-043). Passes when that phone gets back
# into the match and both see it end with the same winner.
#   tools/net/smoke_test.sh [path/to/godot]
set -u
GODOT="${1:-godot}"
PORT=7787  # the proxy listens on 7777, where the app connects
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --server --port=$PORT --test-tools > "$LOG/server.log" 2>&1 &
SERVER=$!
python3 tools/net/lag_proxy.py --listen=7777 --to=$PORT --delay=60 --jitter=10 --loss=1 --cut-client=2 --cut=24:9 > "$LOG/proxy.log" 2>&1 &
PROXY=$!
sleep 3
"$GODOT" --headless --path . -- --net-bot --name=ANA --fighter=rammer --look=toxic,m8_toxic,m5_toxic --quit-after=150 > "$LOG/a.log" 2>&1 &
A=$!
sleep 1
"$GODOT" --headless --path . -- --net-bot --name=BEN --fighter=rammer --look=frost,border_gold,title_rank_1_gold --quit-after=150 > "$LOG/b.log" 2>&1 &
B=$!
wait $A; RA=$?
wait $B; RB=$?
kill $SERVER $PROXY 2>/dev/null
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
for LINE in "look ANA=toxic,m8_toxic,m5_toxic" "look BEN=frost,border_gold,title_rank_1_gold"; do
  if ! grep -q "$LINE" "$LOG/a.log" || ! grep -q "$LINE" "$LOG/b.log"; then
    echo "FAIL: both phones should have '$LINE'"; exit 1
  fi
done
# Both came for the same hero: only one may have it, and nobody else either (D-086)
HEROES=$(grep -o "heroes .*" "$LOG/a.log" | cut -d' ' -f2-)
if [ -z "$HEROES" ] || [ -n "$(tr ' ' '\n' <<< "$HEROES" | sort | uniq -d)" ] || [ "$(tr ' ' '\n' <<< "$HEROES" | grep -c '^rammer$')" != 1 ]; then
  echo "FAIL: every hero should be there once, with one rammer: '$HEROES'"; exit 1
fi
grep -q "is back in room" "$LOG/server.log" || { echo "FAIL: the phone that lost its connection did not get back in"; cat "$LOG/proxy.log"; exit 1; }
grep -q "quick match .*: 2 players" "$LOG/server.log" || { echo "FAIL: the two phones were not matched together"; exit 1; }
echo "PASS: one phone reconnected mid-match and both saw $WA"
