#!/usr/bin/env bash
# Mechanical convention checks for dbt models. Exits non-zero on violation.
# "As of" logic uses the fixed reference date, never the wall clock,
# so every run produces the same numbers.
set -euo pipefail
cd "$(dirname "$0")/.."

# Code lines only: comment lines (starting with --) may name the banned functions.
if grep -rniE --include='*.sql' 'current_date|current_timestamp|\bnow\(\)' dbt/models dbt/macros \
    | grep -vE ':[0-9]+:[[:space:]]*(--|\{#)'; then
    echo "error: wall-clock functions are banned in dbt/models and dbt/macros" >&2
    exit 1
fi
echo "conventions ok"
