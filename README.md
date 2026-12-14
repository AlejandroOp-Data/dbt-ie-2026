# dbt-ie Repository

## Overview

This is your starting point for the Analytics Engineering with dbt course. Over the sessions you'll build a complete dbt project on **BigQuery**, a real cloud data warehouse, the same way analytics engineers work in industry: everyone shares one warehouse and develops in their own dataset.

The repo starts almost empty on purpose:

- `models/sources.yml` declares the 14 raw ecommerce tables that live in the `raw` dataset in BigQuery. Every model, test, macro and snapshot is yours to build.
- `data/` holds the same raw tables as Parquet files, for working offline with DuckDB.
- `class_material/` has the session slides.

---

## Before the first class

Send your instructor:

1. The **Google account** email you'll use for BigQuery. Any Google account works, including one created with your university email.
2. Your **GitHub username**.

Your instructor grants you access to the course BigQuery project. Your personal dataset is named after your GitHub username: `dbt_<your_github_username>`.

---

## Setup with GitHub Codespaces (recommended)

Codespaces runs a ready-made development environment in your browser: Python, dbt, the Google Cloud CLI and VS Code extensions are already installed. Nothing to install on your computer, and it's identical on Mac and Windows.

### 1. Fork the repository

Go to [`https://github.com/dgarhdez/dbt-ie-2026`](https://github.com/dgarhdez/dbt-ie-2026) and click **Fork** (top-right). This creates your own copy at `https://github.com/YOUR_USERNAME/dbt-ie-2026`.

### 2. Create a codespace

On **your fork**, click **Code → Codespaces → Create codespace on main**. The first start takes a few minutes while it installs everything.

### 3. Log in to Google Cloud

In the codespace terminal, run:

```bash
gcloud auth application-default login --no-launch-browser
```

Open the link it prints, sign in with the Google account you gave your instructor, and paste the code back into the terminal. You only do this once per codespace.

### 4. Check that everything works

```bash
dbt debug
dbt show --inline "select * from {{ source('raw', 'orders') }}" --limit 5
```

`dbt debug` should end with `All checks passed!` and show `schema: dbt_<your_github_username>`: that's your personal dataset. dbt creates it in BigQuery the first time you build a model. The second command should print five orders.

> **Until the course BigQuery project is live**, the default target is `local` (DuckDB), so `dbt debug` shows `schema: main` and you can skip step 3. Once BigQuery is ready, **Sync fork** to switch to it.

### Codespaces tips

- The free GitHub plan includes about 60 hours a month on the default machine. A codespace stops after 30 idle minutes; stop it yourself from [github.com/codespaces](https://github.com/codespaces) when you're done.
- Your files persist between sessions, but **commit and push often**: a codespace that's unused for 30 days is deleted.
- **Getting new course material:** on your fork's GitHub page, click **Sync fork → Update branch**, then run `git pull` in the codespace.

---

## Setup on your own computer (alternative)

Use this if you can't use Codespaces. On Mac and Linux, `setup.sh` installs the tools for you (the same script Codespaces runs); on Windows you install them by hand.

### Prerequisites

- **Git** (for cloning the repository)
- **A code editor** — we recommend [VSCode](https://code.visualstudio.com/) with the [dbt Power User](https://marketplace.visualstudio.com/items?itemName=innoverio.vscode-dbt-power-user) extension
- On Windows only: **Python 3.10, 3.11, or 3.12**, the **`uv` package manager** and the **Google Cloud CLI** (`gcloud`). On Mac and Linux, `setup.sh` installs these.

#### macOS

1. **Open Terminal** (⌘ + Space → type `Terminal`).
2. **Install Homebrew** (if you don't have it) — a package manager for macOS. `setup.sh` uses it to install the Google Cloud CLI:

    ```bash
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    ```

3. **Install Git**:

    ```bash
    brew install git
    ```

#### Windows

We strongly recommend using **PowerShell** (not Command Prompt) for the commands below. Search for "PowerShell" in the Start menu and open it.

1. **Install Python**:
    - Download from [python.org/downloads](https://www.python.org/downloads/).
    - During installation, **check the box "Add Python to PATH"**. This is critical.

2. **Install Git**:
    - Download from [git-scm.com/download/win](https://git-scm.com/download/win).
    - Accept the default options during installation.

3. **Install the Google Cloud CLI**:
    - Download the installer from [cloud.google.com/sdk/docs/install](https://cloud.google.com/sdk/docs/install) and accept the defaults.

4. **Install `uv`** (in PowerShell):

    ```powershell
    powershell -ExecutionPolicy ByPass -c "irm https://astral.sh/uv/install.ps1 | iex"
    ```

    Close and reopen PowerShell, then verify with `uv --version` and `gcloud --version`.

### 1. Fork and clone the repository

1. **Fork**: go to [`https://github.com/dgarhdez/dbt-ie-2026`](https://github.com/dgarhdez/dbt-ie-2026) and click **Fork** (top-right).
2. **Clone your fork** (replace `YOUR_USERNAME`):

    ```bash
    git clone https://github.com/YOUR_USERNAME/dbt-ie-2026.git
    cd dbt-ie-2026
    ```

> Don't clone `dgarhdez/dbt-ie-2026` directly — you won't be able to push your work to it.

### 2. Install the project

**macOS / Linux:**

```bash
bash setup.sh
```

It installs `uv` and the Google Cloud CLI if you don't have them, then the Python and dbt packages. It's safe to re-run.

**Windows (PowerShell):**

```powershell
uv sync
uv run dbt deps
```

Either way, you get a virtual environment at `.venv/` with the exact versions pinned in `uv.lock`, so everyone in the class has the *same* environment: dbt-core with the BigQuery and DuckDB adapters, Polars, and sqlfluff. `uv` downloads a compatible Python (3.10–3.12) if yours is missing or too new.

> To add or remove a package later, use `uv add <package>` or `uv remove <package>`. Don't install things with plain `pip` — it won't update `pyproject.toml`.

### 3. Activate the virtual environment

**macOS / Linux:**

```bash
source .venv/bin/activate
```

**Windows (PowerShell):**

```powershell
.\.venv\Scripts\Activate.ps1
```

> **Windows note:** If you see an error about execution policies, run this once in PowerShell and try again:
> ```powershell
> Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
> ```

Once activated, you should see `(dbt-ie)` at the beginning of your terminal prompt.

> **Tip:** If you'd rather not activate every time, prefix any command with `uv run` — e.g. `uv run dbt debug`.

### 4. Tell dbt who you are

Codespaces does this for you. On your own computer, set `GITHUB_USER` to your GitHub username so dbt knows which dataset is yours.

**macOS / Linux** (add the line to `~/.zshrc` or `~/.bashrc` so it sticks):

```bash
export GITHUB_USER=your-github-username
```

**Windows (PowerShell)**, then close and reopen PowerShell:

```powershell
setx GITHUB_USER your-github-username
```

### 5. Log in to Google Cloud and check

```bash
gcloud auth application-default login
dbt debug
dbt show --inline "select * from {{ source('raw', 'orders') }}" --limit 5
```

---

## How dbt connects

The repo ships with a `profiles.yml` at the project root that everyone shares; you never need to edit it. dbt picks it up automatically when you run commands from the project folder.

| Target | Where it builds | Used for |
|---|---|---|
| `dev` (default once BigQuery is live) | BigQuery dataset `dbt_<your_github_username>` | Everyday development |
| `ci`, `prod` | BigQuery datasets `ci_…` / `prod_…` | GitHub Actions in your fork (session 13) |
| `local` (default until then) | `my_database.duckdb` on disk | Working offline |

### Working offline with DuckDB

```bash
python create_db.py           # loads data/*.parquet into my_database.duckdb (raw schema)
dbt debug --target local
```

Add `--target local` to any dbt command to run it against DuckDB instead of BigQuery.

---

## Troubleshooting

### BigQuery

- **`Env var required but not provided: 'GITHUB_USER'`** — You're outside Codespaces and haven't set `GITHUB_USER`. See step 4 of the local setup.
- **`default credentials were not found`** or **`Reauthentication is needed`** — Run the `gcloud auth application-default login` command again.
- **`Access Denied` / `does not have bigquery.jobs.create permission`** — Either your access hasn't been granted yet, or you logged in with a different Google account than the one you gave your instructor. Log in again with the right account; if it persists, tell your instructor.

### macOS

- **`command not found: uv`** — Restart your terminal after installing `uv`, or add `~/.local/bin` to your `PATH`.
- **`xcrun: error: invalid active developer path`** — Install Xcode command line tools: `xcode-select --install`.
- **Permission denied when activating venv** — Make sure you ran `uv sync` inside the project folder and are using `source .venv/bin/activate` (not just running the script).

### Windows

- **`uv` / `python` / `git` / `gcloud` is not recognized** — The installer didn't add it to `PATH`. Reinstall making sure to add it to `PATH` (for Python, check **"Add Python to PATH"**), then restart PowerShell.
- **`cannot be loaded because running scripts is disabled on this system`** — Run `Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser` in PowerShell, confirm with `Y`, then retry.
- **Long path errors when cloning** — Enable long paths in Git: `git config --global core.longpaths true`.
- **Commands from the class slides don't work** — The slides use macOS/Linux syntax. Replace `source .venv/bin/activate` with `.\.venv\Scripts\Activate.ps1`, and `python` with `py` if needed.

---

## Notes

- Dependencies live in `pyproject.toml`; the resolved lockfile is `uv.lock`. Use `uv add` / `uv remove` to change them — don't edit either file by hand unless you know what you're doing.
- If you encounter issues with `uv`, refer to its [documentation](https://docs.astral.sh/uv/) or run `uv --help`.
- Instructors: warehouse setup lives in [`warehouse_setup/`](warehouse_setup/README.md).

---

## Contributing

Feel free to submit issues or pull requests to improve this repository.

---

## License

This project is licensed under the MIT License.
