#!/usr/bin/env bash
# Runs the development libSQL server (sqld) on 127.0.0.1:${SQLD_PORT:-8381}. Tokens are required.
#   npm run db:server     # then, in another terminal: npm run db:tunnel
set -euo pipefail
cd "$(dirname "$0")/.."
if [ ! -f .data/sqld-jwt-public.pem ]; then
  echo "No keys yet. Run: node scripts/sqld-token.mjs" >&2
  exit 1
fi
exec sqld \
  --db-path .data/drinkchangu.sqld \
  --http-listen-addr "127.0.0.1:${SQLD_PORT:-8381}" \
  --auth-jwt-key-file .data/sqld-jwt-public.pem \
  --no-welcome
