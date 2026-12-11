"""Fetch the Berka (PKDD'99) dataset from Kaggle into data/raw/ as 8 CSVs.

The CTU relational MariaDB (relational.fel.cvut.cz) is unreachable from some
networks, so the source is the Kaggle mirror marceloventura/the-berka-dataset.
Files are copied as-is: ';' delimiter, raw columns, original YYMMDD dates.
Output dir is gitignored (data/raw/).

Usage: uv run python scripts/export_berka.py [--out data/raw]
"""
import argparse
import shutil
from pathlib import Path

import kagglehub

DATASET = "marceloventura/the-berka-dataset"
# table name -> expected data rows (published dataset counts)
EXPECTED_ROWS = {
    "account": 4500,
    "client": 5369,
    "disposition": 5369,
    "district": 77,
    "loan": 682,
    "order": 6471,
    "trans": 1056320,
    "card": 892,
}
# Kaggle file stem -> table name, where they differ
RENAMES = {"disp": "disposition"}


def count_rows(path: Path) -> int:
    with path.open("rb") as f:
        return sum(1 for _ in f) - 1  # minus header


def export(out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)

    src = Path(kagglehub.dataset_download(DATASET))
    for f in sorted(src.glob("*.csv")):
        table = RENAMES.get(f.stem, f.stem)
        shutil.copyfile(f, out / f"{table}.csv")

    bad = []
    for table, expected in EXPECTED_ROWS.items():
        path = out / f"{table}.csv"
        if not path.exists():
            bad.append(f"{table}: missing")
            continue
        n = count_rows(path)
        print(f"{table}: {n} rows")
        if n != expected:
            bad.append(f"{table}: {n} rows, expected {expected}")
    if bad:
        raise SystemExit("row count check failed:\n" + "\n".join(bad))


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="data/raw", type=Path)
    export(ap.parse_args().out)


if __name__ == "__main__":
    main()
