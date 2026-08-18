#!/bin/sh
set -eu

SCRAPER_PID=""
WEB_STATUS=0

cleanup() {
  status=$?

  if [ -n "${SCRAPER_PID:-}" ] && kill -0 "$SCRAPER_PID" 2>/dev/null; then
    kill "$SCRAPER_PID" 2>/dev/null || true
    wait "$SCRAPER_PID" 2>/dev/null || true
  fi

  exit "$status"
}

trap 'cleanup' INT TERM EXIT

if [ "${RUN_SCRAPER:-true}" = "true" ]; then
  python main.py &
  SCRAPER_PID=$!
fi

python -m uvicorn api.app:app --host 0.0.0.0 --port 8765
WEB_STATUS=$?

if [ -n "${SCRAPER_PID:-}" ]; then
  kill "$SCRAPER_PID" 2>/dev/null || true
  wait "$SCRAPER_PID" 2>/dev/null || true
fi

exit "$WEB_STATUS"
