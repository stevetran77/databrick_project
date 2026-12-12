# Berka Banking Lakehouse

A retail-banking lakehouse on **Databricks + dbt**, built on the Berka (PKDD'99) dataset: who holds accounts, how money moves, and which loans go bad.

> **Status: work in progress.** Bronze ingestion and project scaffolding are done. Silver/gold dbt models, prod deployment and tests are still being built (see [Roadmap](#roadmap)).

## Architecture

```
Kaggle mirror ──► data/raw/*.csv ──► UC Volume ──► bronze (8 tables, all STRING)
  export_berka.py                  ingest_bronze.py        │
                                                           ▼  dbt source()
                                           silver (staging views, typed + renamed)
                                                           │
                                                           ▼
                                           gold (marts, tables)

Orchestration: Databricks Workflows dbt task, defined in a Databricks Asset Bundle
```

| Layer | Schema | Built by | Notes |
|---|---|---|---|
| Bronze | `bronze` | `scripts/ingest_bronze.py` | Faithful copy of the CSVs. Every column is raw `STRING`, original `YYMMDD` dates, no casting. |
| Silver | `silver` | dbt (`staging` views, `intermediate` ephemeral) | Typing, renaming, cleaning. |
| Gold | `gold` | dbt (`marts` tables) | Business-facing facts and dimensions. |

Catalogs per environment: `fintech_dev` (dev), `fintech_prod` (prod).

## Dataset

[Berka dataset](https://sorry.vse.cz/~berka/challenge/pkdd1999/berka.htm) from the PKDD'99 Discovery Challenge: anonymised transactions of a Czech bank, 1993–1998. 8 tables, about 1.06M transactions (`trans`), 4,500 accounts, 682 loans. Entity relationships are in [docs/erd.md](docs/erd.md); domain terms are in [GLOSSARY.md](GLOSSARY.md).

Source used here is the Kaggle mirror [`marceloventura/the-berka-dataset`](https://www.kaggle.com/datasets/marceloventura/the-berka-dataset), because the original CTU relational server is unreachable from some networks.

Citation: Berka, P. (1999). *Workshop notes on Discovery Challenge PKDD'99.*

## Repository layout

```
databricks.yml        Asset Bundle: dev and prod targets, variables
resources/dbt_job.yml Workflows job running `dbt deps` + `dbt build`
scripts/              export_berka.py (Kaggle -> CSV), ingest_bronze.py (CSV -> bronze)
dbt/                  dbt project: models/{staging,intermediate,marts}, macros, tests
docs/                 ERD and agent docs
GLOSSARY.md           Domain language (Client, Account, Disposition, ...)
```

## Prerequisites

- Databricks workspace with Unity Catalog and a SQL warehouse
- [Databricks CLI](https://docs.databricks.com/dev-tools/cli/) authenticated (`databricks auth login`)
- [uv](https://docs.astral.sh/uv/) and Python 3.12
- Kaggle access for `kagglehub` (public dataset, no token normally needed)

## Setup

```bash
uv sync
```

Set your workspace host and warehouse in [databricks.yml](databricks.yml) (`targets.*.workspace.host`, `variables.warehouse_id`). The dbt dev profile in [dbt/profiles.yml](dbt/profiles.yml) uses OAuth browser login, so no secrets are stored. `DATABRICKS_HOST` and `DATABRICKS_HTTP_PATH` override its defaults.

## Run

### 1. Load bronze (one command)

```bash
uv run python scripts/ingest_bronze.py --catalog fintech_dev
```

Downloads the dataset, uploads CSVs to a Volume, creates the 8 bronze tables, and checks row counts against the published dataset. Safe to re-run: files are overwritten and tables are `CREATE OR REPLACE`.

### 2. Build silver and gold with dbt (dev)

```bash
cd dbt
uv run dbt deps
uv run dbt build
```

### 3. Deploy and run via the bundle

```bash
databricks bundle validate -t dev
databricks bundle deploy -t dev
databricks bundle run berka_dbt -t dev
```

Use `-t prod` for prod (`fintech_prod`).

## Key decisions

- **Bronze ingestion lives outside dbt.** `trans` has about 1M rows, and keeping ingestion out of dbt keeps bronze a replayable copy that models cannot mutate. dbt starts at `source()`.
- **Original 1993–1998 dates are kept.** No shifting to recent dates.
- **Databricks Workflows, not Airflow.** Workflows already runs dbt tasks natively. Airflow would need a local host that stops scheduling when the laptop is off.
- **Kaggle mirror as source.** The CTU server is not reliably reachable.

## Roadmap

- [x] Scaffold Databricks + dbt project
- [x] Ingest Berka into bronze
- [ ] Loan risk slice (`fct_loan`)
- [ ] Monthly account balance (`fct_account_balance_monthly`)
- [ ] Incremental `fct_transaction`
- [ ] Client 360 mart
- [ ] Prod end-to-end via bundle
- [ ] dbt docs and model descriptions
