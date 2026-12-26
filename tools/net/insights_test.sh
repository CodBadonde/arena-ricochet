#!/usr/bin/env bash
# Crash reports and play counts (D-096): a real server and headless copies of the
# app. Nothing may be written down or sent without a server or without a yes; after
# a yes, a crash and a script mistake arrive once, without anything a player typed.
#   tools/net/insights_test.sh [path/to/godot]
set -u
GODOT="${1:-godot}"
GAME=7767
PORT=7768
DIR=$(mktemp -d)
SERVER=0

server_on() {
  XDG_DATA_HOME="$DIR/server" "$GODOT" --headless --path . -- --server --port=$GAME --accounts-dir="$DIR/accounts" >> "$DIR/server.log" 2>&1 &
  SERVER=$!
  for _ in $(seq 60); do
    [ "$(grep -c "\[accounts\] listening" "$DIR/server.log")" -ge "$1" ] && return
    sleep 0.25
  done
  fail "the server did not start"
}
server_off() { [ $SERVER -ne 0 ] && kill $SERVER && wait $SERVER 2>/dev/null; SERVER=0; }
fail() { echo "FAIL: $1"; tail -n 20 "$DIR"/*.log; server_off; exit 1; }

phone() {  # phone NAME STEPS [server address]
  echo "--- phone $1: $2"
  XDG_DATA_HOME="$DIR/$1" timeout 60 "$GODOT" --headless --path . -- --account --account-server="${3-127.0.0.1:$PORT}" --account-steps="$2" > "$DIR/$1.log" 2>&1
  local result=$?
  grep "\[account-bot\]" "$DIR/$1.log"
  [[ "$2" == *die ]] && { [ $result -ne 0 ] || fail "phone $1 should have died"; return; }
  [ $result -eq 0 ] || fail "phone $1"
}

phone none "quiet,answer:no,quiet,oops,quiet" ""   # no server: can't even be switched on
server_on 1
phone a "unasked,oops,unasked"
phone no "answer:no,quiet,oops,quiet"
phone a "answer:yes,oops,oops,sent,solo,die"       # the mistake counts once; then a crash in a battle
server_off
phone a "unsent"                                   # finds out about the crash, with no connection
server_on 2
phone a "sent,answer:no,quiet"
server_off
REPORT="$(XDG_DATA_HOME="$DIR/server" "$GODOT" --headless --path . -- --insights-report --accounts-dir="$DIR/accounts" 2>&1)"
echo "$REPORT"
has() { grep -qF "$1" <<< "$REPORT" || fail "the report should say: $1"; }
has "install              1 of 1"
has "solo     started 1, finished 0, left early 0"
has "ended by a crash: 1 of 1"
has "1x stopped: Unknown"
has "1x error: Invalid access to property or key '…' on a base object of type 'Dictionary'."
has "res://tests/account_bot.gd:"
has "where: battle solo "
if grep -rq "SECRET NAME" "$DIR/accounts" "$DIR/a/godot/app_userdata"/*/insights*.cfg*; then fail "something a player typed got out"; fi
if grep "SCRIPT ERROR" "$DIR/server.log"; then fail "server errors"; fi
rm -r "$DIR"
echo "PASS: nothing without a server or a yes; crashes and mistakes arrive once, without names"
