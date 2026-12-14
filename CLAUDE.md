# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a **teaching repository** for an Analytics Engineering with dbt course (15 sessions), targeting dbt Analytics Engineering Certification preparation. It uses **BigQuery** as the warehouse (one shared course project, one dataset per student) with an ecommerce dataset (14 source tables as Parquet files in `data/`, loaded into the BigQuery `raw` dataset). DuckDB remains available as an offline `local` target.

The repo is in its **day-0 state**: the only dbt asset is `models/sources.yml`. Students build every model, test, macro, seed and snapshot during the course, in their own fork, usually from a GitHub Codespace (`.devcontainer/`).

This is **`dgarhdez/dbt-ie-2026`**, the repo students fork. It starts from a single day-0 commit so its history holds no solutions; `dgarhdez/dbt-ie` keeps the previous year's full project and history. Everything pushed to `main` reaches students through **Sync fork**: never commit solutions here (instructor answers live in gitignored `documentation/session_*_live_coding.md`).

## Common Commands

```bash
# Environment setup (dependencies in pyproject.toml, Python pinned to >=3.10,<3.13)
bash setup.sh               # One-shot setup (uv, gcloud, Python + dbt packages); Codespaces runs it on create
uv sync                     # Creates .venv/, resolves deps, writes uv.lock
source .venv/bin/activate   # macOS/Linux (Windows: .\.venv\Scripts\Activate.ps1)
# Or skip activation entirely and prefix commands with `uv run`, e.g. `uv run dbt debug`
dbt deps                    # Install dbt packages (from packages.yml)

# Warehouse setup (instructor only, see warehouse_setup/README.md)
uv run python warehouse_setup/load_raw.py --project <project-id>   # Load data/*.parquet into BigQuery `raw`
./warehouse_setup/grant_students.sh <project-id>                   # Grant students from warehouse_setup/students.csv

# Offline DuckDB copy (for the `local` target)
python create_db.py         # Load Parquet files into the `raw` schema of my_database.duckdb

# dbt commands (default target is `local` = DuckDB until the BigQuery project is live, then `dev` = dataset dbt_<GITHUB_USER>)
dbt debug                   # Verify connection
dbt show --inline "select * from {{ source('raw', 'orders') }}" --limit 5   # Day-0 smoke test
dbt run                     # Build all models
dbt run -s staging          # Build only staging layer
dbt run -s +mart_orders     # Build mart_orders and all upstream dependencies
dbt run -s model_name       # Build a single model
dbt test                    # Run all tests
dbt test -s model_name      # Test a single model
dbt seed                    # Load seed files
dbt build                   # Run + test + seed + snapshot in DAG order

# SQL linting
sqlfluff lint models/       # Lint SQL files
sqlfluff fix models/        # Auto-fix SQL files

# Slide decks — convert a Marp markdown file to PDF (images in ../img/ are referenced with relative paths)
npx --yes @marp-team/marp-cli class_material/<file>.md --pdf --allow-local-files
# Example: npx --yes @marp-team/marp-cli class_material/01_intro_ae_dbt_structure.md --pdf --allow-local-files

# Diagrams — Mermaid sources live in img/diagrams/*.mmd and render to sibling *.svg files.
./render_diagrams.sh              # re-render every .mmd in img/diagrams/
./render_diagrams.sh layers       # re-render one (matches basename without .mmd)
# Reference in slides as:  ![center w:1100](../img/diagrams/<name>.svg)
# Always re-render diagrams before rebuilding PDFs if the .mmd source changed.
```

## Architecture

**Target three-layer model DAG** (built by students during the course): Sources → Staging → Intermediate → Marts

- **Sources** (`models/sources.yml`): 14 raw tables in the `raw` dataset (BigQuery) / `raw` schema (DuckDB `local` target). This is the only dbt asset in the day-0 repo.
- **Staging** (`models/staging/`): one `stg_*` view per source
- **Intermediate** (`models/intermediate/`): `int_*` models — joins, window functions, aggregations that combine staging models
- **Marts** (`models/marts/`): `dim_*` (dimensions) and `mart_*` (facts/aggregates)

**Warehouse layout** (one BigQuery project): `raw` (instructor-loaded, read-only for students), `dbt_<github_user>` (each student's dev dataset), `ci_<github_user>` / `prod_<github_user>` (built by GitHub Actions in each fork, session 13).

## Key Conventions

- **SQL style**: lowercase keywords, identifiers, functions, literals (enforced by `.sqlfluff`)
- **Naming**: `stg_[table]`, `int_[descriptive]`, `dim_[entity]`, `mart_[metric]`
- **dbt profile**: located at `profiles.yml` in the project root. dbt 1.5+ finds it automatically when commands are run from the project directory, overriding any global `~/.dbt/profiles.yml`. Targets: `dev`, `ci` and `prod` use the `bigquery` adapter with `method: oauth` (Application Default Credentials); the dataset name is derived from `GITHUB_USER` (set automatically in Codespaces) or `GITHUB_REPOSITORY_OWNER` (GitHub Actions), so students never edit the file. `local` uses `duckdb` with `my_database.duckdb` and is the default target until the BigQuery project is live (flip `target:` to `dev`, and `dialect` in `.sqlfluff` to `bigquery`, in the same commit that sets the project ID). The BigQuery project ID is set once in `profiles.yml`.
- **Packages**: dbt_utils, codegen, dbt_expectations (see `packages.yml`)

## Course Materials

`class_material/` contains 15 session slide decks in Marp markdown format. `documentation/syllabus_2.md` (current syllabus, aligned with dbt Fundamentals cert) and `documentation/certification.md` provide the course outline and certification prep details. `documentation/publishing_strategy.md` (gitignored, instructor-only) describes how the repo is published to students. `notebooks/` has Jupyter notebooks for DuckDB exploration and Python model tutorials.
