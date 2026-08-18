#!/bin/sh
set -eu

SCRAPER_PID=""
WEB_STATUS=0

ASSESSMENT_MODE="${ASSESSMENT_MODE:-${JOB_SCRAPER_ASSESSMENT_MODE:-false}}"
case "$ASSESSMENT_MODE" in
  true|TRUE|1|yes|YES|on|ON) ASSESSMENT_MODE=true ;;
  *) ASSESSMENT_MODE=false ;;
esac

RUN_SCRAPER="${RUN_SCRAPER:-false}"
case "$RUN_SCRAPER" in
  true|TRUE|1|yes|YES|on|ON) RUN_SCRAPER=true ;;
  *) RUN_SCRAPER=false ;;
esac

cleanup() {
  status=$?

  if [ -n "${SCRAPER_PID:-}" ] && kill -0 "$SCRAPER_PID" 2>/dev/null; then
    kill "$SCRAPER_PID" 2>/dev/null || true
    wait "$SCRAPER_PID" 2>/dev/null || true
  fi

  exit "$status"
}

trap 'cleanup' INT TERM EXIT

if [ "$RUN_SCRAPER" = "true" ]; then
  export JOB_SCRAPER_ASSESSMENT_MODE="$ASSESSMENT_MODE"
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
