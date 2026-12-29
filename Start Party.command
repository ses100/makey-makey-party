#!/bin/bash
# Double-click to start the party site. Keep this window open during the party.
cd "$(dirname "$0")"
PORT=8765
PID=$(lsof -tiTCP:$PORT -sTCP:LISTEN 2>/dev/null)
if [ -n "$PID" ] && ! ps -o command= -p $PID | grep -q serve.py; then kill $PID; sleep 1; PID=""; fi
if [ -z "$PID" ]; then
  /usr/bin/python3 tools/serve.py $PORT >/dev/null 2>&1 &
  sleep 1
fi
open -a "Google Chrome" "http://localhost:$PORT/index.html"
echo "🎉 Party site is running at http://localhost:$PORT  (keep this window open, close it after the party)"
wait
