#!/usr/bin/env bash
# Google Play sign-in test (D-088): a real account server, a stand-in for Google
# and headless copies of the app with a user folder each.
#   tools/net/google_test.sh [path/to/godot]
set -u
GODOT="${1:-godot}"
GAME=7787
PORT=7788
GOOGLE=7789
DIR=$(mktemp -d)
echo '{"web":{"client_id":"123-test.apps.googleusercontent.com","client_secret":"test+secret/&="}}' > "$DIR/client.json"
python3 tools/net/fake_google.py $GOOGLE & FAKE=$!
XDG_DATA_HOME="$DIR/server" "$GODOT" --headless --path . -- --server --port=$GAME --accounts-dir="$DIR/accounts" --test-tools \
  --google-client="$DIR/client.json" --google-api="http://127.0.0.1:$GOOGLE" > "$DIR/server.log" 2>&1 & SERVER=$!
trap 'kill $SERVER $FAKE 2>/dev/null; wait 2>/dev/null; rm -rf "$DIR"' EXIT
for _ in $(seq 60); do grep -q "\[accounts\] listening" "$DIR/server.log" && break; sleep 0.25; done
grep -q "sign-in is on" "$DIR/server.log" || { echo "FAIL: the server did not start with Google on"; cat "$DIR/server.log"; exit 1; }

phone() {  # phone NAME GOOGLE_PLAYER STEPS
  echo "--- phone $1 ($2): $3"
  XDG_DATA_HOME="$DIR/$1" timeout 90 "$GODOT" --headless --path . -- --account --account-server="127.0.0.1:$PORT" --fake-google="$2" --account-steps="$3" > "$DIR/$1.log" 2>&1
  local result=$?
  grep "\[account-bot\]" "$DIR/$1.log"
  if [ $result -ne 0 ] || grep "SCRIPT ERROR" -A4 "$DIR/$1.log"; then
    echo "FAIL: phone $1"; tail -n 20 "$DIR/$1.log"; exit 1
  fi
}

ana() {
  phone a ana "linked,coins:500,saved,has:500"                    # linked by itself
  phone b ana "restored:500,coins:20,saved,has:520"               # a new phone: nothing to type
  phone a ana "gets:520"
  phone c nobody "notlinked:,coins:5,saved,has:5"                 # not signed in to Google Play: still saved
  phone c ana "choice:phone,linked,has:5"                         # played before signing in: asked, kept this phone's
  phone d ana "restored:5"                                        # so Google Play now leads there
}
bob() {
  phone e bob "linked,coins:70,saved"
  phone e cat "has:70,saved"                                      # another Google player on the phone: account kept
  phone f nobody "coins:9,saved"
  phone f bob "choice:online,linked,has:70"                       # asked, took the account's
  phone f bob "newcode:$DIR/code,linked"                          # a new code lets go of Google, then links again
  phone g bob "restored:70,delete,off:deleted,has:70"
  phone g bob "off:deleted,on,linked,has:70"                      # the deleted account doesn't come back
}
others() {
  phone h liar "notlinked:no_google,coins:3,saved"                # Google says no: the account works without
  phone i slow "notlinked:no_google,saved"                        # Google doesn't answer
  phone j eve "linked"
  phone j new "saved,replace,linked"                              # moved to a different Google player
  phone k eve "linked,has:0"                                      # so the old one is free again
}
# Different players, so they can run side by side
ana > "$DIR/ana.txt" & A=$!
bob > "$DIR/bob.txt" & B=$!
others > "$DIR/others.txt" & C=$!
bad=0
for job in $A $B $C; do wait $job || bad=1; done
cat "$DIR"/ana.txt "$DIR"/bob.txt "$DIR"/others.txt
[ $bad -eq 0 ] || { tail -n 20 "$DIR/server.log"; exit 1; }
if grep -r "gana\|gbob\|token-\|test+secret" "$DIR/accounts" "$DIR/server.log"; then echo "FAIL: something private was written down"; exit 1; fi
if grep "SCRIPT ERROR" -A4 "$DIR/server.log"; then echo "FAIL: server errors"; exit 1; fi
echo "PASS: Google Play links accounts, brings them back on a new phone, and never holds up saving"
