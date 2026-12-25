#!/usr/bin/env bash
set -euo pipefail

docker compose up -d

for _ in {1..60}; do
    if bash "$(dirname "$0")/sqlcmd.sh" -b -Q "SELECT 1" > /dev/null 2>&1; then
        echo "SQL Server is ready"
        exit 0
    fi
    sleep 2
done

docker compose logs mssql
echo "SQL Server did not start" >&2
exit 1
