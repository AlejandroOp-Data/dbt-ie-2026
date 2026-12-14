---
marp: true
theme: ie-class
paginate: true
size: 16:9
math: katex
author:
  - name: Daniel Garcia
  - email: dgarciah@faculty.ie.edu
  - url: www.linkedin.com/in/dgarhdez
header: '<img src="../img/ie_logo.png" width="60"><span>Session 2 &mdash; Environment, Sources &amp; First Models &middot; <a href="mailto:dgarciah@faculty.ie.edu">dgarciah@faculty.ie.edu</a></span>'
---

<!-- _class: lead -->

# Analytics Engineering: Session 2

## Getting Started with dbt Platform, Sources & First Models

---

## Agenda

- The course environment: fork, Codespaces, dev container
- dbt Core vs the dbt platform
- The project: `dbt_project.yml`, `profiles.yml` and targets
- The raw data and **sources**
- Your first **staging models**
- Dependencies: `ref()`, the DAG and lineage
- First **quality checks**
- Next session: moving to BigQuery

---

## A Note on Today's Warehouse

Our course warehouse is **BigQuery**, and it's being set up this week.

Today everything runs on **DuckDB**, a small database file inside your codespace, through the `local` target.

> The SQL you write today moves to BigQuery **unchanged**. Only the *target* changes, and that's exactly the point of dbt.

---

<!-- _class: divider -->

# The Course Environment

## Fork, Codespaces and the dev container

---

## How We'll Work

![center w:1150](../img/diagrams/dev_environment.svg)

You never install anything on your laptop: your fork runs in a **GitHub Codespace**, a cloud computer with VS Code in the browser.

---

## The Pieces

<style scoped>table { font-size: 0.72em; }</style>

| Piece | What it is | Why we use it |
| :--- | :--- | :--- |
| **Your fork** | Your copy of the course repo on GitHub | Your work, your history, your pull requests |
| **Codespace** | A cloud machine with VS Code in the browser | Same setup for everyone, nothing to install |
| **`devcontainer.json`** | The recipe for that machine | Python 3.12 and the VS Code extensions, every time |
| **`setup.sh`** | The install script | uv, Python packages, dbt packages, gcloud, DuckDB copy |
| **dbt Core** | Open-source CLI that compiles and runs your SQL | The tool of this course |
| **BigQuery** | Google's cloud data warehouse | Where the data lives, from next session |

---

## dbt Core vs the dbt Platform

<style scoped>table { font-size: 0.74em; }</style>

| | dbt Core | dbt platform (formerly dbt Cloud) |
| :--- | :--- | :--- |
| What | Open-source command-line tool | Managed service built around dbt |
| Where you write code | Any editor (we: VS Code in Codespaces) | Studio IDE in the browser |
| How it connects | `profiles.yml` | Connections and environments set up in the UI |
| Scheduling & CI | You bring it (GitHub Actions, Airflow…) | Built-in jobs, CI, Catalog |
| Cost | Free | Free developer seat, paid team plans |

*The same project code runs on both. We use Core hands-on; the exam also asks about platform concepts (environments, jobs, CI), which we cover in the deployment session.*

---

## What Is a Dev Container?

<style scoped>pre { font-size: 0.66em; }</style>

A **dev container** is a full development environment packaged as a container. `.devcontainer/devcontainer.json` is its recipe, and Codespaces reads it every time it creates a machine.

```json
{
  "image": "mcr.microsoft.com/devcontainers/python:1-3.12-bookworm",
  "onCreateCommand": "bash setup.sh",
  "customizations": {
    "vscode": {
      "extensions": ["innoverio.vscode-dbt-power-user", "ms-python.python", "..."]
    }
  }
}
```

Everyone gets the same Python, packages and extensions, so *"it works on my machine"* stops being a problem.

---

## What Happens When You Create a Codespace

1. GitHub starts a cloud machine from the **image** (Debian + Python 3.12).
2. It runs **`setup.sh`**, before VS Code opens:
   - installs `uv` and runs `uv sync`: dbt-core, the BigQuery and DuckDB adapters, sqlfluff
   - runs `dbt deps`: the packages listed in `packages.yml`
   - runs `create_db.py`: loads `data/*.parquet` into `my_database.duckdb`
   - installs the `gcloud` CLI, to log in to BigQuery
3. It installs the **VS Code extensions**, including dbt Power User.
4. It puts `.venv/bin` on your `PATH`, so `dbt` works in any terminal.

*`setup.sh` is plain bash: read it and you know exactly what's on your machine. On a Mac or Linux laptop, `bash setup.sh` gives you the same setup.*

---

## Codespaces House Rules

- **Free quota**: about 60 hours a month on the default machine. A codespace stops after 30 idle minutes; stop it yourself at [github.com/codespaces](https://github.com/codespaces) when you're done.
- **Your files survive stops**, but a codespace unused for 30 days is deleted. **Commit and push** at the end of every session.
- **New course material**: on your fork's GitHub page, **Sync fork → Update branch**, then `git pull` in the codespace.
- **Need a package?** `uv add <package>`, never plain `pip install`: uv records it in `pyproject.toml` and `uv.lock`.

---

## Hands-on 1: Your Environment

1. Fork [`github.com/dgarhdez/dbt-ie-2026`](https://github.com/dgarhdez/dbt-ie-2026) and keep the default name.
2. On **your fork**: **Code → Codespaces → Create codespace on main**. The first start takes a few minutes.
3. While it builds, open `.devcontainer/devcontainer.json` and `setup.sh`, and match each line to the previous slides.
4. When the terminal is ready:

```bash
dbt --version
dbt debug
```

**Checkpoint:** `dbt debug` ends with **`All checks passed!`**

<!--
~15 min. Common issues: creating the codespace on dgarhdez/dbt-ie-2026 instead of the fork (they can't push); `dbt: command not found` means setup.sh failed: Cmd+Shift+P → Codespaces: View Creation Log.
-->

---

<!-- _class: divider -->

# The dbt Project

## dbt_project.yml, profiles.yml and targets

---

## Repo Tour

```
dbt-ie-2026/
├── .devcontainer/       # the codespace recipe
├── setup.sh             # the install script
├── dbt_project.yml      # the project: name, profile, folders
├── profiles.yml         # where dbt connects (targets)
├── packages.yml         # dbt packages: dbt_utils, codegen, dbt_expectations
├── models/
│   └── sources.yml      # the raw tables: the only model file today!
├── macros/  tests/  seeds/  snapshots/  analyses/     # empty, yours to fill
├── data/                # the raw data as Parquet files
├── create_db.py         # Parquet → DuckDB, for the local target
├── class_material/      # these slides
└── warehouse_setup/     # instructor scripts, you won't need them
```

---

## `dbt_project.yml`: What the Project Is

<style scoped>pre { font-size: 0.58em; }</style>

```yaml
name: 'dbt_ie'
version: '1.0.0'
config-version: 2

profile: 'default'               # which profile in profiles.yml to use

model-paths: ["models"]          # where dbt looks for each kind of file
analysis-paths: ["analyses"]
test-paths: ["tests"]
seed-paths: ["seeds"]
macro-paths: ["macros"]
snapshot-paths: ["snapshots"]

target-path: "target"            # where compiled SQL and artifacts go

vars:                            # project-wide variables
  'dbt_date:time_zone': 'Europe/Madrid'   # time zone for dbt_expectations' date tests
```

Every dbt project has exactly one. Later we'll add **folder-level configs** here (materializations, tags).

---

## `profiles.yml`: Where dbt Connects

<style scoped>pre { font-size: 0.6em; } ul { font-size: 0.9em; }</style>

```yaml
default:
  target: local          # today; switches to dev once BigQuery is ready
  outputs:
    dev:
      type: bigquery
      method: oauth
      project: <course-project>
      dataset: "dbt_{{ env_var('GITHUB_USER') | lower | replace('-', '_') }}"
      location: EU
    ci:   ...            # GitHub Actions, later in the course
    prod: ...            # GitHub Actions, later in the course
    local:
      type: duckdb
      path: my_database.duckdb
      schema: main
```

- One file for the whole class: **you never edit it**.
- Codespaces sets `GITHUB_USER`, so your BigQuery dataset is `dbt_<your_github_username>`.
- No passwords: you'll log in with `gcloud` next session.

---

## Targets Are Environments

<style scoped>table { font-size: 0.8em; } pre { font-size: 0.7em; }</style>

| Target | Warehouse | Where your models land | Who uses it |
| :--- | :--- | :--- | :--- |
| `local` | DuckDB file | schema `main` | You, today |
| `dev` | BigQuery | dataset `dbt_<you>` | You, from next session |
| `ci` | BigQuery | dataset `ci_<you>` | GitHub Actions, on pull requests |
| `prod` | BigQuery | dataset `prod_<you>` | GitHub Actions, on merge |

```bash
dbt build                  # uses the default target from profiles.yml
dbt build --target dev     # pick one explicitly (or set DBT_TARGET=dev)
```

*Same code, different place: that's how teams keep development work away from production.*

---

<!-- _class: divider -->

# Sources

## Declaring the raw data

---

## The Raw Data: an Online Store

![center w:780](../img/diagrams/raw_erd.svg)

14 tables (plus `marketing_campaigns`, which stands alone). In BigQuery they live in the `raw` dataset. In real life, a loading tool such as Fivetran or Airbyte puts them there.

---

## What Is a Source?

A **source** declares a table that something **other than dbt** loaded into the warehouse.

- You read it with `{{ source('raw', 'orders') }}` and never hardcode `raw.orders`.
- It's the starting point of the DAG, so dbt draws it in the lineage graph.
- If the raw data moves (another database or schema), you change **one** line.
- You can **document** and **test** sources, and check their **freshness**.

---

## Our `sources.yml`

```yaml
version: 2

sources:
  - name: raw            # the name you use in source('raw', ...)
    schema: raw          # where the tables live: BigQuery dataset / DuckDB schema
    tables:
      - name: customers
        description: "Customer data including demographics, geographic info, and segment"
      - name: orders
        description: "Order headers with status, totals, and payment info"
      # ... 12 more tables
```

There's no `database:` key, so dbt uses the target's: the DuckDB file today, the BigQuery project next session.

---

## What `source()` Compiles To

| Target | `{{ source('raw', 'orders') }}` becomes |
| :--- | :--- |
| `local` | `"my_database"."raw"."orders"` |
| `dev` | `` `<course-project>`.`raw`.`orders` `` |

dbt fills in the right database and the right quoting for each warehouse. **Your code doesn't change.**

You can see it yourself after any build, in `target/compiled/dbt_ie/models/...`

---

## Query a Source Without Building Anything

```bash
dbt show --inline "select * from {{ source('raw', 'orders') }}" --limit 5
```

`dbt show` compiles your SQL, runs it and prints a preview. **Nothing is created** in the warehouse.

In VS Code, dbt Power User does the same: write a query in a `.sql` file and press **Cmd/Ctrl + Enter** to see the results in a panel.

---

## Hands-on 2: Meet the Data

Use `dbt show --inline` (or Power User) to answer:

1. How many orders are there for each `status`?
2. What does `orders.order_date` look like: a date or text? What are the first and last order dates? *Hint (DuckDB): `typeof(order_date)`*
3. Which `customer_segment` values exist, and how many customers are in each?
4. `raw.customers` has a `total_orders` column. Remember it, because we'll check it later.

**Bonus:** in `sources.yml`, add a `columns:` list with descriptions for the `orders` table.

<!--
~10 min. Answers:
1. completed 1747, shipped 378, pending 265, cancelled 71, refunded 39 (2,500 orders).
2. VARCHAR (text): '2023-12-23 22:49:46' to '2025-12-22 22:49:46'. That's why staging casts it.
3. Bronze 752, Silver 427, Gold 244, Platinum 77.
-->

---

<!-- _class: divider -->

# Staging Models

## One clean model per source

---

## Where Staging Fits

![center w:1100](../img/diagrams/layers.svg)

**Staging is the only layer that reads sources.** Everything downstream reads staging models through `ref()`.

---

## Staging: Do's and Don'ts

**Do:**
- **Rename** columns so they're consistent: `status` → `order_status`
- **Cast** to the right type: text → `timestamp` or `date`
- **Clean** lightly: trim, standardize casing
- Keep it **1:1**: one staging model per source table

**Don't:**
- **Join** other tables (that's intermediate)
- **Aggregate** with `group by` (that's intermediate or marts)
- Add **business logic**: keep staging boring

---

## Anatomy of a Staging Model

<style scoped>pre { font-size: 0.66em; }</style>

```sql
-- models/staging/stg_orders.sql
with source as (
    select * from {{ source('raw', 'orders') }}
),

renamed as (
    select
        order_id,
        customer_id,
        status as order_status,
        payment_method,
        total_amount,
        cast(order_date as timestamp) as ordered_at
        -- ... plus the remaining columns
    from source
)

select * from renamed
```

---

## Why This Shape?

- **`source` CTE**: the only place the model reads raw data.
- **`renamed` CTE**: one line per column, so every rename and cast is easy to spot.
- **Final `select *` from the last CTE**: to debug, point it at any CTE and look.

**Conventions:**

- The file name is the model name: `stg_orders.sql` builds `stg_orders`.
- Staging models use the `stg_` prefix and live in `models/staging/`.
- dbt's default materialization is a **view**, which is exactly what staging wants.

---

## Build It, Look at It

```bash
dbt build -s stg_orders              # create the view (and run its tests)
dbt show -s stg_orders --limit 5     # preview the result
```

```
1 of 1 OK created sql view model main.stg_orders ........ [OK in 0.02s]
Done. PASS=1 WARN=0 ERROR=0 SKIP=0 TOTAL=1
```

- `-s` (short for `--select`) picks what to build. Without it, dbt builds everything.
- Open `target/compiled/dbt_ie/models/staging/stg_orders.sql`: `source()` has become `"my_database"."raw"."orders"`.
- Today the view lands in DuckDB's `main` schema. Next session it lands in `dbt_<you>` in BigQuery.

---

## Hands-on 3: Your First Staging Models

1. Create `models/staging/stg_orders.sql` with **all 14 columns**: `status` → `order_status`, `order_date` → `ordered_at` (`timestamp`).
2. Create `models/staging/stg_customers.sql`: `registration_date` → `registered_on` (`date`).
   **Leave out** `total_orders` and `total_spent`. Why might we not trust pre-computed totals?
3. Build both and preview one:

```bash
dbt build -s staging
dbt show -s stg_customers --limit 5
```

**Checkpoint:** `Done. PASS=2 WARN=0 ERROR=0 SKIP=0 TOTAL=2`

<!--
~20 min. Full solutions in documentation/session_02_live_coding.md.
-s staging selects every model in models/staging/.
-->

---

<!-- _class: divider -->

# Dependencies & Lineage

## ref() and the DAG

---

## `ref()`: Models That Build on Models

<style scoped>pre { font-size: 0.6em; }</style>

```sql
-- models/intermediate/int_customer_orders.sql
with customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select * from {{ ref('stg_orders') }}
),

order_counts as (
    select customer_id, count(*) as order_count
    from orders
    group by customer_id
)

select
    customers.customer_id,
    customers.customer_segment,
    coalesce(order_counts.order_count, 0) as order_count
from customers
left join order_counts on customers.customer_id = order_counts.customer_id
```

---

## `source()` vs `ref()`

| | `source('raw', 'orders')` | `ref('stg_orders')` |
| :--- | :--- | :--- |
| Points to | A table loaded **outside** dbt | A model **in this project** |
| Declared in | `sources.yml` | The model's own `.sql` file |
| Built by dbt? | No | Yes, before anything that refs it |
| Used in | Staging models | Everything after staging |

Both draw an edge in the **DAG** (directed acyclic graph). dbt reads those edges to decide the build order, so you never have to.

---

## The DAG We Just Built

<style scoped>table { font-size: 0.78em; }</style>

![center w:720](../img/diagrams/first_dag.svg)

| Command | What it selects |
| :--- | :--- |
| `dbt build -s stg_orders` | Just that model (and its tests) |
| `dbt build -s stg_orders+` | It and everything **downstream** |
| `dbt build -s +int_customer_orders` | It and everything **upstream** |
| `dbt ls -s +int_customer_orders` | Lists those nodes without building anything |

---

## Seeing Lineage

**dbt Power User:** open any model and look at the **Lineage** panel: upstream on the left, downstream on the right.

**dbt docs:** a website generated from your project.

```bash
dbt docs generate      # writes target/manifest.json and catalog.json
dbt docs serve         # Codespaces offers "Open in Browser" for port 8080
```

Click a model, then the graph icon in the bottom-right corner to see its lineage.

*In the dbt platform, the same graph lives in **Catalog**.*

---

## Hands-on 4: Dependencies

<style scoped>pre { font-size: 0.66em; }</style>

1. Create `models/intermediate/int_customer_orders.sql` from the slide.
2. Run `dbt build -s +int_customer_orders`. What gets built, and in which order?
3. Look at the lineage in Power User and in `dbt docs serve`.
4. **Inspect the result:** does our `order_count` agree with `raw.customers.total_orders`?

```bash
dbt show --inline "
  select count(*) as customers,
         sum(case when c.total_orders = o.order_count then 1 else 0 end) as matching
  from {{ source('raw', 'customers') }} as c
  join {{ ref('int_customer_orders') }} as o using (customer_id)"
```

Which number would you put on a dashboard?

<!--
~15 min. Only 250 of 1,500 customers match. The source's pre-computed total_orders is stale or wrong: derive metrics from the facts (orders), don't trust pre-aggregated source columns. This is why stg_customers drops total_orders and total_spent.
-->

---

<!-- _class: divider -->

# Quality Checks

## Tests as assertions

---

## What a dbt Test Is

A test is a query that returns **the rows that break a rule**.
**0 rows → PASS. Any rows → FAIL.**

| Generic test | The rule |
| :--- | :--- |
| `unique` | No duplicate values in the column |
| `not_null` | No nulls in the column |
| `accepted_values` | Only values from a given list |
| `relationships` | Every value exists in another model (a foreign key) |

*These 4 ship with dbt. Packages such as `dbt_utils` and `dbt_expectations` add many more.*

---

## Adding Tests: `stg_orders.yml`

<style scoped>pre { font-size: 0.58em; }</style>

```yaml
version: 2

models:
  - name: stg_orders
    description: "One row per order, cleaned from raw.orders."
    columns:
      - name: order_id
        data_tests:
          - unique
          - not_null
      - name: customer_id
        data_tests:
          - relationships:
              to: ref('stg_customers')
              field: customer_id
      - name: order_status
        data_tests:
          - accepted_values:
              values: ['completed', 'shipped', 'pending', 'cancelled']
```

*Older projects write `tests:` instead of `data_tests:`. Both work.*

---

## When a Test Fails

<style scoped>pre { font-size: 0.6em; } ul { font-size: 0.9em; }</style>

```
3 of 7 FAIL 1 accepted_values_stg_orders_order_status__completed__shipped__pending__cancelled
7 of 7 SKIP relation main.int_customer_orders

Failure in test accepted_values_stg_orders_order_status__... (models/staging/stg_orders.yml)
  Got 1 result, configured to fail if != 0
  compiled code at target/compiled/dbt_ie/models/staging/stg_orders.yml/accepted_values_...sql

Done. PASS=5 WARN=0 ERROR=1 SKIP=1 TOTAL=7
```

- **`FAIL 1`**: the test query returned 1 row, i.e. one value outside the list.
- **`SKIP`**: `dbt build` won't build `int_customer_orders` on top of a model that failed its tests.
- The **compiled test SQL** is a normal query: run it to see the offending rows.

---

## Fix the Data, or Fix the Expectation?

```bash
dbt show --inline "select order_status, count(*) as n from {{ ref('stg_orders') }} group by 1"
```

- 39 orders are **`refunded`**: a real status we forgot. **Fix the test** by adding it to the list.
- If it were garbage, say `'complted'`, you'd **fix the data**: clean it in staging, or tell the team that owns the source.
- Tests make your assumptions **explicit**, and a failure is the start of a conversation.

*For a known issue you accept for now, a test can warn instead of fail: `config: {severity: warn}`.*

---

## Hands-on 5: Quality Checks

1. Add `models/staging/stg_orders.yml` from the slide and run `dbt build`. Read the failure: which model was skipped, and why?
2. Fix the expectation and run `dbt build` again.
3. Create `models/staging/stg_customers.yml`:
   - `customer_id`: `unique` and `not_null`
   - `email`: `unique`
   - `customer_segment`: `accepted_values` (look the values up!)

**Checkpoint:** `dbt build` → `Done. PASS=11 WARN=0 ERROR=0 SKIP=0 TOTAL=11`

**Bonus:** sources can be tested too. Add `unique` and `not_null` to `order_id` under `orders` in `sources.yml`, then run `dbt test -s source:raw.orders`.

<!--
~15 min. 11 = 3 models + 4 tests on stg_orders + 4 tests on stg_customers. With the bonus: 13.
-->

---

<!-- _class: divider -->

# Wrapping Up

## Save your work, and what changes next session

---

## Save Your Work

In the codespace terminal (or the **Source Control** panel in VS Code):

```bash
git add models/
git commit -m "First staging models, tests and int_customer_orders"
git push
```

Your work now lives in **your fork** on GitHub, not just in the codespace.

*From the Git session on, we'll work in branches with pull requests into your fork's `main`, the way teams do it.*

---

## Next Session: Switching to BigQuery

Once the warehouse is ready:

1. **Commit and push** your work (previous slide).
2. On your fork: **Sync fork → Update branch**. In the codespace: `git pull`. This brings in the course project ID and switches the default target to `dev`.
3. Log in once: `gcloud auth application-default login --no-launch-browser`
4. Run `dbt build`. Your models appear in BigQuery under **`dbt_<your_github_username>`**.

**Nothing in your models changes.**

---

## Check Yourself

1. A staging model needs the raw `orders` table. Should it use `ref()` or `source()`? Why?
2. A test query returns 3 rows. Did it pass or fail?
3. `dbt build` runs and the `unique` test on `stg_orders.order_id` fails. What happens to `int_customer_orders`?
4. What does `dbt build -s +int_customer_orders` build?
5. Next week you switch from the `local` target to `dev`. Which of your model files change?

<!--
Answers:
1. source(): the table is loaded outside dbt and declared in sources.yml. ref() is for models in the project.
2. Fail: any returned row is a failure.
3. It's skipped: dbt build doesn't build on top of a model whose tests failed.
4. stg_customers, stg_orders, int_customer_orders, plus the tests on them.
5. None. The target only changes where dbt connects; the compiled SQL adapts.
-->

---

## What Have We Learned in This Session

- Our environment: **fork → Codespace** (dev container + `setup.sh`) → warehouse
- **dbt Core vs the dbt platform**: same project, different ways to run it
- `dbt_project.yml` describes the project; `profiles.yml` holds the **targets**
- **Sources** declare the raw data; read them with `source()`
- **Staging models**: rename, cast, 1:1 with sources, materialized as views
- **`ref()`** builds the DAG; select parts of it with `+`; see it as **lineage**
- **Generic tests** (`unique`, `not_null`, `accepted_values`, `relationships`) and how `dbt build` skips models downstream of a failure

**Next session:** dbt Core on BigQuery.

---

## Work!

- Create staging models for `order_items`, `products` and `payments`: rename, cast, one file each.
- Add `unique` and `not_null` to every primary key, and a `relationships` test to every foreign key that points to a staging model you've built.
- Add a description to every column of `stg_orders` and `stg_customers`.
- Run `dbt build` until everything passes, then **commit and push**.
