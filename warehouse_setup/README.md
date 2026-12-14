# Warehouse setup (instructor only)

One BigQuery project for the whole class. Students never run anything in this folder.

| Dataset | Who writes to it | How it's created |
|---|---|---|
| `raw` | Instructor | `load_raw.py` |
| `dbt_<github_user>` | Each student, from their Codespace | dbt, on their first run |
| `ci_<github_user>`, `prod_<github_user>` | GitHub Actions in each fork (session 13) | dbt |

The course data is under 1 MB, so 14 students stay far inside BigQuery's free tier
(1 TB of queries and 10 GB of storage per month).

## 1. Create the project

Create it under your personal Google account, not a university Workspace organization:
organization policies often block granting access to `@gmail.com` accounts.

```bash
gcloud projects create <project-id>
gcloud billing accounts list                       # find your billing account ID
gcloud billing projects link <project-id> --billing-account=<billing-account-id>
gcloud services enable bigquery.googleapis.com --project=<project-id>
```

Billing must be on. The free BigQuery sandbox blocks DML, so incremental models and snapshots
would fail, and it deletes tables after 60 days. You still pay nothing inside the free tier.

## 2. Add the guardrails (Cloud console)

- **Budget alert**: Billing → Budgets & alerts → create a budget of ~10 EUR with email alerts.
- **Per-student daily cap**: IAM & Admin → Quotas → search "Query usage per day per user"
  (BigQuery API) → set it to ~50 GiB. One student querying a big public dataset can't run up a bill.

`profiles.yml` also caps every dbt query at 10 GB (`maximum_bytes_billed`).

## 3. Load the raw data

```bash
gcloud auth application-default login
uv run python warehouse_setup/load_raw.py --project <project-id>
```

Creates the `raw` dataset in `EU` and loads one table per file in `data/`. Re-running replaces the tables.

## 4. Grant the students access

Collect each student's Google account email and GitHub username (a form works), then:

```bash
cp warehouse_setup/students.example.csv warehouse_setup/students.csv   # gitignored: holds emails
# fill in students.csv
./warehouse_setup/grant_students.sh <project-id>
```

Each student gets `roles/bigquery.user` on the project (run queries, create their own datasets)
and `roles/bigquery.dataViewer` on `raw`. They can't read or write each other's datasets.
Re-run the script when someone joins late.

Students can use any Google account, including one created with their university email.

## 5. Smoke test as yourself

Replace `your-gcp-project-id` in `profiles.yml` (don't commit yet), then:

```bash
export GITHUB_USER=<your-github-username>
uv run dbt debug --target dev
uv run dbt show --target dev --inline "select count(*) as n_orders from {{ source('raw', 'orders') }}"
```

`dbt debug` should report `schema: dbt_<your_github_username>`, and the query should return 2500.

## 6. Switch the class to BigQuery

Until now the default target is `local` (DuckDB), so students work offline while you set this up.
In `profiles.yml`, change `target: local` to `target: dev`; in `.sqlfluff`, change `dialect = duckdb`
to `dialect = bigquery` (the linter compiles models with the default target). Commit both, with the
project ID, to `main` of the course repo. Then each student:

1. On their fork: **Sync fork → Update branch**, then `git pull` in the codespace.
2. `gcloud auth application-default login --no-launch-browser`
3. `dbt build`: their models appear in BigQuery under `dbt_<github_user>`.

Only change those two files in that commit: Sync fork merges cleanly as long as the upstream commit
doesn't touch files students edit (models, `sources.yml`).
