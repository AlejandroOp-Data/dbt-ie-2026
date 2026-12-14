#!/usr/bin/env bash
# One-time setup for the course: uv, Python packages, dbt packages and the Google Cloud CLI.
# Codespaces runs it for you when the codespace is created (.devcontainer/devcontainer.json).
# On your own Mac or Linux machine, run it from the repo folder:  bash setup.sh
# Safe to re-run: anything already installed is skipped.
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v uv > /dev/null; then
  echo "==> Installing uv"
  curl -LsSf https://astral.sh/uv/install.sh | sh
  export PATH="$HOME/.local/bin:$PATH"
fi

echo "==> Installing Python packages"
uv sync

echo "==> Installing dbt packages"
uv run dbt deps

echo "==> Loading the offline DuckDB copy of the raw data"
uv run python create_db.py > /dev/null

if ! command -v gcloud > /dev/null; then
  echo "==> Installing the Google Cloud CLI"
  if [[ "$(uname)" == "Darwin" ]] && command -v brew > /dev/null; then
    brew install --cask google-cloud-sdk
  elif command -v apt-get > /dev/null; then
    curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
      | sudo gpg --dearmor --yes -o /usr/share/keyrings/cloud.google.gpg
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
      | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list > /dev/null
    # The Codespaces Python image ships a Yarn apt source with an expired key, which makes
    # apt-get update fail even though the Google Cloud source updates fine.
    sudo apt-get update -qq 2>/dev/null || true
    sudo apt-get install -y -qq google-cloud-cli
  else
    echo "Couldn't install it automatically. Install it by hand: https://cloud.google.com/sdk/docs/install" >&2
  fi
fi

echo
echo "Setup done. Next steps:"
if [[ "${CODESPACES:-}" == "true" ]]; then
  echo "  gcloud auth application-default login --no-launch-browser"
else
  if [[ -z "${GITHUB_USER:-}" ]]; then
    echo "  export GITHUB_USER=<your-github-username>"
  fi
  echo "  source .venv/bin/activate"
  echo "  gcloud auth application-default login"
fi
echo "  dbt debug"
