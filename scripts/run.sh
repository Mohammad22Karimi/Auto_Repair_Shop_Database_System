#!/usr/bin/env bash
# Runs sql/project.sql and sql/tests.sql against a PostgreSQL 15+ database.
#
# Usage:
#   ./scripts/run.sh
#   DB_NAME=auto_repair_shop DB_USER=postgres DB_HOST=localhost DB_PORT=5432 ./scripts/run.sh
#   ./scripts/run.sh --skip-tests

set -euo pipefail

DB_NAME="${DB_NAME:-auto_repair_shop}"
DB_USER="${DB_USER:-postgres}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-5432}"
SKIP_TESTS=0

for arg in "$@"; do
  case "$arg" in
    --skip-tests)
      SKIP_TESTS=1
      ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--skip-tests]" >&2
      exit 1
      ;;
  esac
done

if ! command -v psql >/dev/null 2>&1; then
  echo "Error: psql was not found in PATH. Install PostgreSQL 15+ client tools or run via Docker." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT_SQL="$REPO_ROOT/sql/project.sql"
TESTS_SQL="$REPO_ROOT/sql/tests.sql"

echo "==> Applying schema, triggers, views, and seed data: $PROJECT_SQL"
psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -f "$PROJECT_SQL"

if [ "$SKIP_TESTS" -eq 0 ]; then
  echo "==> Running verification queries and tests: $TESTS_SQL"
  psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -f "$TESTS_SQL"
fi

echo "==> Done."
