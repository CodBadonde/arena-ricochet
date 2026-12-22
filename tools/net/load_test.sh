#!/usr/bin/env bash
# Load test (D-043): one server and N simulated phones, all encrypted, on this
# machine. Prints the server's figures and what the phones saw.
#   tools/net/load_test.sh <godot> <players> [seconds] [port] [client processes]
# Healthy: rate stays near 60, tick_p99_ms under 16.7, all phones connected.
set -u
GODOT="$1"; PLAYERS="$2"; SECS="${3:-50}"; PORT="${4:-7790}"; PROCS="${5:-3}"
LOG=$(mktemp -d)
"$GODOT" --headless --path . -- --server --port="$PORT" --max-players=$((PLAYERS + 10)) --stats=10 --tls-dir="$LOG/tls" > "$LOG/server.log" 2>&1 &
SERVER=$!
sleep 2
PIDS=()
for ((i = 0; i < PROCS; i++)); do
  N=$((PLAYERS / PROCS + (i < PLAYERS % PROCS ? 1 : 0)))
  "$GODOT" --headless --path . -- --load-clients="$N" --port="$PORT" --seconds="$SECS" > "$LOG/c$i.log" 2>&1 &
  PIDS+=($!)
done
wait "${PIDS[@]}"
SERVER_CPU=$(ps -o cputimes= -p $SERVER | tr -d ' ')
kill $SERVER 2>/dev/null
echo "== $PLAYERS players (server used ${SERVER_CPU}s of CPU)"
grep -h "\[stats\]" "$LOG/server.log" | tail -4
grep -h "\[load\]" "$LOG"/c*.log
grep -h "SCRIPT ERROR\|ERROR:" "$LOG"/*.log | sort | uniq -c | head -5
rm -rf "$LOG"
