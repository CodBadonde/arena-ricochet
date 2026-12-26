#!/usr/bin/env bash
# Rewards test (D-091): two headless phones with accounts play a real online
# match on a real server. Passes when both get paid from the result the server
# wrote down, the phones had worked out the same by themselves, and nobody shows
# a border they don't own. ANA also reports and blocks BEN (D-094).
#   tools/net/rewards_test.sh [path/to/godot]
set -u
GODOT="${1:-godot}"
DIR=$(mktemp -d)
XDG_DATA_HOME="$DIR/server" "$GODOT" --headless --path . -- --server --no-imports --accounts-dir="$DIR/accounts" > "$DIR/server.log" 2>&1 &
SERVER=$!
trap 'kill $SERVER 2>/dev/null; wait 2>/dev/null' EXIT
for _ in $(seq 60); do grep -q "\[accounts\] listening" "$DIR/server.log" && break; sleep 0.25; done
phone() {  # phone NAME LOOK
  XDG_DATA_HOME="$DIR/$1" "$GODOT" --headless --path . -- --net-bot --rewards --name="$1" --look="$2" ${3:-} --quit-after=170 \
    --account-server=127.0.0.1:7778 --official-server=127.0.0.1 > "$DIR/$1.log" 2>&1
}
phone ANA shark,border_gold,title_tycoon --report & A=$!
phone BEN robo,border_none,title_rookie & B=$!
wait $A; RA=$?
wait $B; RB=$?
grep -h "\[net-bot\]\|\[account\]" "$DIR/ANA.log" "$DIR/BEN.log"
fail() { echo "FAIL: $1"; tail -n 20 "$DIR/server.log"; exit 1; }
if grep -h "SCRIPT ERROR" -A4 "$DIR"/*.log; then fail "script errors"; fi
[ $RA -eq 0 ] && [ $RB -eq 0 ] || fail "exit codes $RA/$RB"
for NAME in ANA BEN; do
  PHONE=$(grep -o "phone says.*" "$DIR/$NAME.log" | cut -d' ' -f3-)
  PAID=$(grep -o "server says matches.*" "$DIR/$NAME.log" | cut -d' ' -f3-)
  [ -n "$PAID" ] && [ "$PHONE" == "$PAID" ] || fail "$NAME worked out '$PHONE' but the server says '$PAID'"
  grep -q "matches=1 .*receipt=true" <<< "$PAID" || fail "$NAME was not paid from the server's result: $PAID"
  grep -q "look ANA=robo,border_none,title_rookie$" "$DIR/$NAME.log" || fail "ANA should not be able to show what isn't theirs"
done
grep -h "server says matches" "$DIR/ANA.log" "$DIR/BEN.log" | grep -q "trophies=[1-9]" || fail "nobody got Trophies"
[ "$(grep -o "report [a-z]*$" "$DIR/ANA.log" | tr '\n' ' ')" == "report refused report taken " ] || fail "the server should take a report about BEN, but not about someone ANA never met"
grep -q '"reason": "cheat"' "$DIR"/accounts/reports/*.cfg || fail "the report was not kept"
grep -q "met BEN, blocked 1" "$DIR/ANA.log" && grep -rqs '"blocked": {$' "$DIR/accounts/accounts" || fail "the block was not saved with the account"
echo "PASS: both were paid what the server saw, the phones had it right, and the report and block arrived"
