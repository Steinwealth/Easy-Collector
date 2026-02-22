#!/usr/bin/env bash
# One-time local setup: ensure secretsprivate/.env exists for POLYGON_API_KEY.
# Run from easyCollector/ or easyCollector/scripts/. For deploy, see SECRETS.md.

set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SECRETS="$ROOT/secretsprivate"
ENV_FILE="$SECRETS/.env"
EXAMPLE="$SECRETS/.env.example"

if [[ ! -f "$EXAMPLE" ]]; then
  echo "❌ $EXAMPLE not found."
  exit 1
fi

if [[ -f "$ENV_FILE" ]]; then
  echo "✅ secretsprivate/.env exists. Ensure POLYGON_API_KEY is set for local runs."
  if grep -q '^POLYGON_API_KEY=.\+' "$ENV_FILE" 2>/dev/null; then
    echo "   POLYGON_API_KEY is set."
  else
    echo "   ⚠️  POLYGON_API_KEY appears empty. Edit $ENV_FILE (e.g. copy from Ultima backend/.env)."
  fi
  exit 0
fi

cp "$EXAMPLE" "$ENV_FILE"
echo "✅ Created secretsprivate/.env from .env.example."
echo "   Edit $ENV_FILE and set POLYGON_API_KEY (you can copy from Ultima Bot backend/.env)."
echo "   For deploy, see easyCollector/SECRETS.md."
