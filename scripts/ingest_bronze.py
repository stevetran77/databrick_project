"""Upload Berka CSVs to the bronze landing Volume and create raw bronze tables.

Re-runnable: files are overwritten, tables are CREATE OR REPLACE.
Bronze keeps every column as STRING, exactly as in the CSV (no casting,
no translation, original YYMMDD dates). Silver does the typing.

One command does everything: export (Kaggle -> data/raw), upload, bronze tables,
row-count check against the published dataset.

Usage: uv run python scripts/ingest_bronze.py [--catalog fintech_dev] [--src data/raw]
                                              [--warehouse-id ID]
"""
import argparse
import json
import subprocess
import sys
from pathlib import Path

from export_berka import EXPECTED_ROWS, export

DEFAULT_WAREHOUSE_ID = "cdbe0c19e8b5ae68"


def run(cmd: list[str]) -> str:
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"command failed: {' '.join(cmd)}\n{r.stderr}{r.stdout}")
    return r.stdout


def sql(statement: str, warehouse_id: str) -> dict:
    body = json.dumps(
        {"warehouse_id": warehouse_id, "statement": statement, "wait_timeout": "50s"}
    )
    out = json.loads(run(["databricks", "api", "post", "/api/2.0/sql/statements", "--json", body]))
    state = out["status"]["state"]
    if state != "SUCCEEDED":
        sys.exit(f"SQL {state}: {out['status'].get('error', out)}\n{statement}")
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--catalog", default="fintech_dev")
    ap.add_argument("--src", default="data/raw", type=Path)
    ap.add_argument("--warehouse-id", default=DEFAULT_WAREHOUSE_ID)
    args = ap.parse_args()
    cat = args.catalog
    volume = f"/Volumes/{cat}/bronze/landing/berka"

    export(args.src)
    for stmt in (
        f"CREATE SCHEMA IF NOT EXISTS {cat}.bronze",
        f"CREATE VOLUME IF NOT EXISTS {cat}.bronze.landing",
    ):
        sql(stmt, args.warehouse_id)

    run(["databricks", "fs", "mkdir", f"dbfs:{volume}"])
    for t in EXPECTED_ROWS:
        src = args.src / f"{t}.csv"
        run(["databricks", "fs", "cp", "--overwrite", str(src), f"dbfs:{volume}/{t}.csv"])
        print(f"uploaded {t}.csv")

    bad = []
    for t, expected in EXPECTED_ROWS.items():
        sql(
            f"CREATE OR REPLACE TABLE {cat}.bronze.`{t}` AS "
            f"SELECT * FROM read_files('{volume}/{t}.csv', format => 'csv', "
            f"delimiter => ';', header => true, inferColumnTypes => false)",
            args.warehouse_id,
        )
        res = sql(f"SELECT count(*) FROM {cat}.bronze.`{t}`", args.warehouse_id)
        n = int(res["result"]["data_array"][0][0])
        print(f"{cat}.bronze.{t}: {n} rows")
        if n != expected:
            bad.append(f"{t}: {n} rows, expected {expected}")
    if bad:
        sys.exit("bronze row count check failed:\n" + "\n".join(bad))


if __name__ == "__main__":
    main()
