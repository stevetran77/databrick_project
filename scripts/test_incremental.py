"""Integration tests for the incremental merge of fct_transaction. Dev catalog only.

dbt unit tests stop before the MERGE, so these run the real model on the warehouse:

1. Rerun: an incremental run on unchanged input leaves the table identical, with no duplicates.
2. Late correction: a loaded row differs from its source (inside the lookback window);
   the next incremental run restores the source values in a single row.

The correction is simulated by making the loaded row stale, so bronze is never touched.
The script rebuilds fintech_dev.gold.fct_transaction first. If it fails midway, rebuild with
`uv run dbt run --select fct_transaction --full-refresh`.

Usage: uv run python scripts/test_incremental.py [--warehouse-id ID]
"""
import argparse
import subprocess
import sys
from pathlib import Path

from ingest_bronze import DEFAULT_WAREHOUSE_ID, sql

TABLE = "fintech_dev.gold.fct_transaction"
DBT_DIR = str(Path(__file__).resolve().parent.parent / "dbt")


def dbt_run(*args: str) -> None:
    cmd = ["dbt", "run", "--target", "dev", "--project-dir", DBT_DIR, "--profiles-dir", DBT_DIR, *args]
    if subprocess.run(cmd).returncode != 0:
        sys.exit("dbt run failed")


def check(ok: bool, message: str) -> None:
    if not ok:
        sys.exit(f"FAIL: {message}")
    print(f"PASS: {message}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--warehouse-id", default=DEFAULT_WAREHOUSE_ID)
    wh = ap.parse_args().warehouse_id

    def query(statement: str) -> list:
        return sql(statement, wh)["result"]["data_array"][0]

    def snapshot() -> list:
        """Row count, distinct keys and a hash over every column of every row."""
        return query(
            "SELECT count(*), count(DISTINCT transaction_id), "
            f"sum(cast(xxhash64(*) AS decimal(38, 0))) FROM {TABLE}"
        )

    dbt_run("--select", "stg_berka__transaction", "fct_transaction", "--full-refresh")
    baseline = snapshot()
    check(baseline[0] == baseline[1], f"baseline has one row per transaction_id ({baseline[0]} rows)")

    dbt_run("--select", "fct_transaction")
    check(snapshot() == baseline, "rerun on the same input changes nothing")

    # The newest row is always inside the lookback window.
    txn_id = query(
        f"SELECT transaction_id FROM {TABLE} ORDER BY transaction_date DESC, transaction_id DESC LIMIT 1"
    )[0]
    # payment_purpose is included because count and total amount alone would not notice it.
    sql(
        f"UPDATE {TABLE} SET amount = amount + 50, payment_purpose = 'stale' "
        f"WHERE transaction_id = {int(txn_id)}",
        wh,
    )
    check(snapshot() != baseline, f"transaction {txn_id} is now stale")

    dbt_run("--select", "fct_transaction")
    check(snapshot() == baseline, "late correction replaces the stale values, with no duplicate row")


if __name__ == "__main__":
    main()
