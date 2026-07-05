#!/usr/bin/env bash
# =============================================================================
# AuctionDB seed runner
# Copies seed_master.sql into the auction_db container and executes it.
#
# Usage:  ./database/seed.sh
# =============================================================================
set -euo pipefail

CONTAINER="${DB_CONTAINER:-auction_db}"
SA_PASSWORD="${SA_PASSWORD:-YourStrong@Passw0rd}"
DB_NAME="${DB_NAME:-AuctionDB}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SQL_FILE="${SCRIPT_DIR}/seed_master.sql"

# sqlcmd lives in different paths across mssql image versions.
SQLCMD="/opt/mssql-tools18/bin/sqlcmd"
if ! docker exec "$CONTAINER" test -x "$SQLCMD" 2>/dev/null; then
  SQLCMD="/opt/mssql-tools/bin/sqlcmd"
fi

echo ">> Copying seed script into container '${CONTAINER}'..."
docker cp "$SQL_FILE" "${CONTAINER}:/tmp/seed_master.sql"

echo ">> Running seed against database '${DB_NAME}'..."
docker exec -i "$CONTAINER" "$SQLCMD" \
  -S localhost -U sa -P "$SA_PASSWORD" -C -d "$DB_NAME" \
  -i /tmp/seed_master.sql

echo ">> Done."
