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
SERVER_TOOLS="--test-tools"

server_on() {
  XDG_DATA_HOME="$DIR/server" "$GODOT" --headless --path . -- --server --port=$GAME --accounts-dir="$DIR/accounts" $SERVER_TOOLS >> "$DIR/server.log" 2>&1 &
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
    echo "FAIL: phone $1"; server_off; tail -n 20 "$DIR/$1.log"; tail -n 20 "$DIR/server.log"; exit 1
  fi
}

phone fresh noserver ""
phone old "coins:300,noserver" ""                           # played before there was a server
server_on 1
phone old "saved,has:300"                                   # keeps what it had
phone a "saved,coins:500,saved,has:500,code:$DIR/code"
phone b "wrong,use:$DIR/code,has:500,coins:20,saved"      # a new phone, with the code
phone a "gets:520"                                          # the first phone catches up by itself
server_off
phone a "coins:1000,waiting,has:1520"                       # no connection: still playable
server_on 2
phone b "coins:7,saved,has:527"                             # played apart
phone a "gets:1527,saved"                                   # adds up, nothing to choose
phone b "gets:1527,saved"
phone a "coins:1,saved,newcode:$DIR/code2"
phone b "off:signed_out,has:1527,use:$DIR/code2,has:1528"
phone a "delete,off:deleted,has:1528"
phone a "off:deleted,coins:2,on,saved,has:1530"             # stays off until switched on again
phone b "off:gone,has:1528"
server_off
SERVER_TOOLS="--no-imports"                                 # as on the real server
server_on 3
phone a "cheat:99999,saved,has:1530"                        # numbers changed in the phone's files don't count
phone a "coins:4000,gets:1530,saved"                        # nor do the test tools
phone a "battles:3,saved,honest"                            # real play gives the same on phone and server
phone c "battles:2,saved,honest,drops,saved,honest"         # also for a new player
phone old2 "coins:300,noserver" ""
phone old2 "gets:0,saved"                                   # old progress is no longer taken over
server_off
if grep "SCRIPT ERROR" "$DIR/server.log"; then echo "FAIL: server errors"; exit 1; fi
rm -r "$DIR"
echo "PASS: accounts save, move between phones, add up, delete, and pay only what was earned"
