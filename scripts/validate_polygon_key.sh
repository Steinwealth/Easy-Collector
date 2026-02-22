#!/usr/bin/env bash
# Test a Polygon API key against the real API (SPY 5m aggregates). No Secret Manager or deploy checks.
# Use this to verify a new key works before adding it to Secret Manager.
#
# Usage:
#   ./scripts/validate_polygon_key.sh                    # use POLYGON_API_KEY from secretsprivate/.env
#   ./scripts/validate_polygon_key.sh --key=YOUR_KEY     # test this key
#   POLYGON_API_KEY=xxx ./scripts/validate_polygon_key.sh   # use env var
#
# Exit 0 = key works (HTTP 200). Exit 1 = key invalid or API error.

set -e
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COLLECTOR_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
ENV_FILE="$COLLECTOR_ROOT/secretsprivate/.env"

RAW=
for a in "$@"; do
  if [[ "$a" == --key=* ]]; then RAW="${a#--key=}"; break; fi
done
if [[ -z "$RAW" ]] && [[ -n "${POLYGON_API_KEY:-}" ]]; then
  RAW="${POLYGON_API_KEY}"
fi
if [[ -z "$RAW" ]] && [[ -f "$ENV_FILE" ]]; then
  RAW=$(grep -E '^POLYGON_API_KEY=' "$ENV_FILE" 2>/dev/null | cut -d= -f2- | sed 's/^["'\'' \t]*//;s/["'\'' \t]*$//' | head -1)
fi

if [[ -z "$RAW" ]]; then
  echo "No key: set POLYGON_API_KEY in secretsprivate/.env, pass --key=YOUR_KEY, or POLYGON_API_KEY=... in env."
  exit 1
fi

# 5-day window so we get data outside US market hours
NOW_MS=$(($(date +%s) * 1000))
FROM_MS=$((NOW_MS - 5 * 24 * 60 * 60 * 1000))
URL="https://api.polygon.io/v2/aggs/ticker/SPY/range/5/minute/${FROM_MS}/${NOW_MS}?apiKey=${RAW}&adjusted=true"
RESP=$(curl -s -w "\n%{http_code}" --max-time 20 "$URL" 2>/dev/null || echo -e "\n000")
BODY=$(echo "$RESP" | sed '$d')
CODE=$(echo "$RESP" | tail -1)

if [[ "$CODE" == "200" ]]; then
  N=$(echo "$BODY" | python3 -c "import sys,json; d=json.load(sys.stdin); print(len(d.get('results') or []))" 2>/dev/null || echo "0")
  echo "OK: Polygon API accepted the key (HTTP 200, $N bars for SPY)."
  exit 0
elif [[ "$CODE" == "403" || "$CODE" == "401" ]]; then
  echo "FAIL: Polygon API $CODE — key invalid, expired, or plan does not include US stocks aggregates."
  echo "Check polygon.io/dashboard (or massive.com) and API keys. Order a new key if discontinued."
  exit 1
elif [[ "$CODE" == "000" ]]; then
  echo "FAIL: Could not reach Polygon API (network error or timeout). Check connectivity and try again."
  exit 1
else
  echo "FAIL: Polygon API HTTP $CODE. Response: ${BODY:0:300}"
  exit 1
fi
