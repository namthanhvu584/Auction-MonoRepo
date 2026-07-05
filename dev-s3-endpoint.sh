#!/usr/bin/env bash
# =============================================================================
# Writes S3_ENDPOINT into .env using the current WSL eth0 IP, so uploaded
# images are reachable from BOTH the backend container and a browser on the
# Windows host (the WSL IP changes on every WSL restart — re-run this then
# `docker compose up -d backend` if images stop loading).
#
# Usage:  ./dev-s3-endpoint.sh && docker compose up -d backend
# =============================================================================
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${SCRIPT_DIR}/.env"

IP="$(hostname -I | awk '{print $1}')"
if [ -z "$IP" ]; then
  echo "!! Could not detect WSL IP; leaving .env unchanged." >&2
  exit 1
fi

# Replace or append S3_ENDPOINT in .env
touch "$ENV_FILE"
grep -v '^S3_ENDPOINT=' "$ENV_FILE" > "${ENV_FILE}.tmp" 2>/dev/null || true
echo "S3_ENDPOINT=http://${IP}:9000" >> "${ENV_FILE}.tmp"
mv "${ENV_FILE}.tmp" "$ENV_FILE"

echo ">> .env updated: S3_ENDPOINT=http://${IP}:9000"
echo ">> Now run:  docker compose up -d backend"
