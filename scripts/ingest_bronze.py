"""Upload Berka CSVs to the bronze landing Volume and create raw bronze tables.

Re-runnable: files are overwritten, tables are CREATE OR REPLACE.
Bronze keeps every column as STRING, exactly as in the CSV (no casting,
no translation, original YYMMDD dates). Silver does the typing.

Usage: uv run python scripts/ingest_bronze.py [--catalog fintech_dev] [--src data/raw]
"""
import argparse
import json
import subprocess
import sys
from pathlib import Path

WAREHOUSE_ID = "cdbe0c19e8b5ae68"
TABLES = ["account", "client", "disposition", "district", "loan", "order", "trans", "card"]


def run(cmd: list[str]) -> str:
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit(f"command failed: {' '.join(cmd)}\n{r.stderr}{r.stdout}")
    return r.stdout


def sql(statement: str) -> dict:
    body = json.dumps(
        {"warehouse_id": WAREHOUSE_ID, "statement": statement, "wait_timeout": "50s"}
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
    args = ap.parse_args()
    cat = args.catalog
    volume = f"/Volumes/{cat}/bronze/landing/berka"

    run(["databricks", "fs", "mkdir", f"dbfs:{volume}"])
    for t in TABLES:
        src = args.src / f"{t}.csv"
        if not src.exists():
            sys.exit(f"missing {src}; run scripts/export_berka.py first")
        run(["databricks", "fs", "cp", "--overwrite", str(src), f"dbfs:{volume}/{t}.csv"])
        print(f"uploaded {t}.csv")

    for t in TABLES:
        sql(
            f"CREATE OR REPLACE TABLE {cat}.bronze.`{t}` AS "
            f"SELECT * FROM read_files('{volume}/{t}.csv', "
            f"format => 'csv', delimiter => ';', header => true)"
        )
        res = sql(f"SELECT count(*) FROM {cat}.bronze.`{t}`")
        print(f"{cat}.bronze.{t}: {res['result']['data_array'][0][0]} rows")


if __name__ == "__main__":
    main()
