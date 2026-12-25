#!/usr/bin/env bash
exec docker exec -i -e SQLCMDPASSWORD="$MSSQL_SA_PASSWORD" mssql-test \
    /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C "$@"
