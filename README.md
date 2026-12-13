# End-to-End Data Engineer Project

A retail-banking lakehouse on **Databricks + dbt**, built on the Berka (PKDD'99) dataset: who holds accounts, how money moves, and which loans go bad.

It takes about 1.06M raw transactions through a medallion pipeline (bronze, silver, gold) and ends in four analytics marts. dbt runs as a Databricks Workflows job, deployed with an Asset Bundle to separate `dev` and `prod` catalogs.

## Architecture

![Medallion layers: Kaggle CSVs land in a Volume, become bronze tables, silver staging views and four gold marts](docs/img/medallion.png)

How the code gets there: dbt is built locally against `fintech_dev`, checked by GitHub Actions on every push, and deployed to `fintech_prod` as a Workflows job through an Asset Bundle.

![Delivery architecture: developer, GitHub with Actions, Asset Bundle, Workflows job, and the dev and prod catalogs](docs/img/architecture.png)

| Layer | Schema | Built by | What it holds |
|---|---|---|---|
| Bronze | `bronze` | `scripts/ingest_bronze.py` | Faithful copy of the CSVs. Every column is a raw `STRING`, original `YYMMDD` dates, no casting. |
| Silver | `silver` | dbt (staging views, one intermediate view) | Typed, renamed, Czech codes translated to English. Originals are kept in `_raw` columns. |
| Gold | `gold` | dbt (tables) | Business-facing facts and a Customer mart. |

Environments are separate Unity Catalog catalogs with the same schema layout: `fintech_dev` and `fintech_prod`.

## Gold marts

| Mart | Grain | Notes |
|---|---|---|
| `fct_loan` | one row per Loan | Bad / Good / Finished Loan flags, Customer age at the loan date and gender. Default Rate = Bad Finished Loans / Finished Loans (13.25% on this dataset). |
| `fct_account_balance_monthly` | one row per Account per month | Dense from the open month to 1998-12. Months without a Transaction carry the previous balance forward. |
| `fct_transaction` | one row per Transaction | Incremental, merged on `transaction_id`. Repeated builds add no duplicates. |
| `client_360` | one row per Customer | Accounts, Cards, Loans, Permanent Orders and latest balance per Customer. |

Domain terms (Client, Customer, Disposition, Owner, Disponent, Bad Loan...) are defined in [GLOSSARY.md](GLOSSARY.md). Table relationships are in [docs/erd.md](docs/erd.md).

## Dataset

[Berka dataset](https://web.archive.org/web/20240718205334/https://sorry.vse.cz/~berka/challenge/pkdd1999/berka.htm) from the PKDD'99 Discovery Challenge: anonymised data of a Czech bank, 1993-1998. 8 tables, 1,056,320 transactions, 4,500 accounts, 682 loans.

The CSVs come from the Kaggle mirror [`marceloventura/the-berka-dataset`](https://www.kaggle.com/datasets/marceloventura/the-berka-dataset), because the original CTU relational server is unreachable from some networks.

Citation: Berka, P. (1999). *Workshop notes on Discovery Challenge PKDD'99.*

## Repository layout

```
databricks.yml         Asset Bundle: dev and prod targets, variables
resources/dbt_job.yml  Workflows job running `dbt deps` + `dbt build`
scripts/               export_berka.py (Kaggle -> CSV), ingest_bronze.py (CSV -> bronze),
                       check_conventions.sh (CI guard)
dbt/                   dbt project: models/{staging,intermediate,marts}, macros, tests
docs/erd.md            Entity relationships of the bronze tables
docs/diagrams/         HTML source of the diagrams (PNG exports in docs/img/)
GLOSSARY.md            Domain language
.github/workflows/     CI: convention check and `dbt parse`
```

## Prerequisites

- A Databricks workspace with Unity Catalog and a SQL warehouse. The free edition works.
- Two empty catalogs named `fintech_dev` and `fintech_prod`. The `bronze`, `silver` and `gold` schemas are created on the first run.
- [Databricks CLI](https://docs.databricks.com/dev-tools/cli/) logged in: `databricks auth login --host <your-workspace-url>`
- [uv](https://docs.astral.sh/uv/) (it installs the pinned Python 3.12 and all dependencies).

## Setup

```bash
git clone https://github.com/stevetran77/databrick_project.git && cd databrick_project
uv sync
```

Point the project at your own workspace by replacing the values below. They are identifiers, not secrets.

| File | What to change |
|---|---|
| `databricks.yml` | `variables.warehouse_id` and both `workspace.host` entries |
| `scripts/ingest_bronze.py` | `DEFAULT_WAREHOUSE_ID` (or pass `--warehouse-id`) |
| `dbt/profiles.yml` | defaults of `DATABRICKS_HOST` and `DATABRICKS_HTTP_PATH` (or set those environment variables) |

dbt authenticates with OAuth in the browser, so no token is stored anywhere.

## Run

### 1. Load bronze

```bash
uv run python scripts/ingest_bronze.py --catalog fintech_dev
```

Downloads the dataset, uploads the CSVs to a Volume, creates the 8 bronze tables and checks the row counts against the published dataset. Safe to re-run.

### 2. Build silver and gold locally (dev)

```bash
cd dbt
uv run dbt deps
uv run dbt build
```

This builds every model and runs all tests (data tests and unit tests).

### 3. Browse the docs

```bash
uv run dbt docs generate && uv run dbt docs serve
```

### 4. Run in prod through the bundle

```bash
uv run python scripts/ingest_bronze.py --catalog fintech_prod
databricks bundle validate -t prod
databricks bundle deploy -t prod
databricks bundle run berka_dbt -t prod
```

The run executes `dbt build` as a Workflows dbt task against `fintech_prod`. Use `-t dev` for the dev target.

## Quality checks

- **dbt tests**: not-null, unique, accepted values, relationships and date ranges on every model, plus singular tests that reconcile marts with staging (no lost loans, no month gaps, no lost transactions).
- **dbt unit tests**: `birth_number` decoding, `YYMMDD` parsing, the Bad Loan flag, balance carry-forward, the same-day transaction chain and the incremental window.
- **Incremental merge tests** (local, dev only): `uv run python scripts/test_incremental.py` checks that a rerun changes nothing and that a late correction replaces the stale row. It full-refreshes `fintech_dev.gold.fct_transaction` first.
- **CI** (`.github/workflows/ci.yml`): bans wall-clock functions in models and runs `dbt parse`. It needs no credentials.
- **Lint** (local): `uv run sqlfluff lint dbt/models dbt/tests`

## Key decisions

- **Bronze ingestion lives outside dbt.** `trans` has over a million rows, and keeping ingestion out of dbt makes bronze a replayable copy that models cannot mutate. dbt starts at `source()`.
- **Bronze keeps every column as `STRING`.** Typing belongs to silver, so a bad value never breaks ingestion.
- **Original 1993-1998 dates are kept.** "As of" logic uses fixed dates (`as_of_date`, `last_data_month`), never `current_date()`, so every run gives the same numbers. CI enforces this.
- **The reported balance is trusted over summed amounts.** The source `balance` drifts slightly from the sum of amounts, and `trans_id` is not chronological within a day, so month-end balance follows the balance chain.
- **Databricks Workflows, not Airflow.** Workflows already runs dbt tasks natively and needs no extra host.
- **Kaggle mirror as source.** The original CTU server is not reliably reachable.

## Limits

- The incremental `fct_transaction` misses rows dated more than 7 days before its newest loaded date. A reconciliation test catches this, and `dbt run --full-refresh` fixes it.
- About 1% of account-days contain transactions that cancel out, so their order cannot be recovered. Their month-end balance may be an intermediate value.
- The job has no schedule. It runs when triggered.

## License

The code is under the [MIT License](LICENSE). It does not cover the Berka dataset, which is not redistributed here. The Kaggle mirror lists the dataset as CC0: Public Domain.
