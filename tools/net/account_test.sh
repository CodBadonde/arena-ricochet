#!/usr/bin/env bash
# Account test (D-057): a real server and headless copies of the app with a user
# folder each, playing two phones of one player. Everything goes over the
# encrypted connection the app uses.
#   tools/net/account_test.sh [path/to/godot]
set -u
GODOT="${1:-godot}"
GAME=7797
PORT=7798
DIR=$(mktemp -d)
SERVER=0

server_on() {
  XDG_DATA_HOME="$DIR/server" "$GODOT" --headless --path . -- --server --port=$GAME --accounts-dir="$DIR/accounts" >> "$DIR/server.log" 2>&1 &
  SERVER=$!
  for _ in $(seq 60); do
    [ "$(grep -c "\[accounts\] listening" "$DIR/server.log")" -ge "$1" ] && return
    sleep 0.25
  done
  echo "FAIL: the server did not start"; cat "$DIR/server.log"; exit 1
}

server_off() { [ $SERVER -ne 0 ] && kill $SERVER && wait $SERVER 2>/dev/null; SERVER=0; }

phone() {  # phone NAME STEPS [server address]
  echo "--- phone $1: $2"
  XDG_DATA_HOME="$DIR/$1" timeout 60 "$GODOT" --headless --path . -- --account --account-server="${3-127.0.0.1:$PORT}" --account-steps="$2" > "$DIR/$1.log" 2>&1
  local result=$?
  grep "\[account-bot\]" "$DIR/$1.log"
  if [ $result -ne 0 ] || grep "SCRIPT ERROR" -A4 "$DIR/$1.log"; then
    echo "FAIL: phone $1"; server_off; tail -20 "$DIR/$1.log" "$DIR/server.log"; exit 1
  fi
}

phone fresh noserver ""
server_on 1
phone a "saved,coins:500,saved,has:500,code:$DIR/code"
phone b "wrong,use:$DIR/code,has:500,coins:20,saved"      # a new phone, with the code
phone a "gets:520"                                          # the first phone catches up by itself
server_off
phone a "coins:1000,waiting,has:1520"                       # no connection: still playable
server_on 2
phone b "coins:7,saved"                                     # played apart
phone a "choice:phone,saved,has:1520"                       # asked, kept this phone's
phone b "gets:1520,saved"                                   # nothing played since: takes it without asking
phone a "coins:1,saved,newcode:$DIR/code2"
phone b "off:signed_out,has:1520,use:$DIR/code2,has:1521"
phone a "delete,off:deleted,has:1521"
phone a "off:deleted,on,saved"                              # stays off until switched on again
phone b "off:gone,has:1521"
server_off
if grep "SCRIPT ERROR" "$DIR/server.log"; then echo "FAIL: server errors"; exit 1; fi
rm -r "$DIR"
echo "PASS: accounts save, move between phones, ask before replacing, and delete"
