"""Load every Parquet file in data/ into the `raw` dataset in BigQuery.

Run once by the instructor, after `gcloud auth application-default login`:

    uv run python warehouse_setup/load_raw.py --project your-gcp-project-id

Safe to re-run: each table is replaced, not appended to.
"""

import argparse
from pathlib import Path

from google.cloud import bigquery


def load_raw(project: str, location: str, data_dir: str = "data", dataset: str = "raw") -> None:
    """Create the `raw` dataset and load one table per Parquet file in `data_dir`."""
    data_path = Path(data_dir)
    parquet_files = sorted(data_path.glob("*.parquet"))
    if not parquet_files:
        raise FileNotFoundError(f"No Parquet files found in {data_path.resolve()}")

    client = bigquery.Client(project=project, location=location)

    raw = bigquery.Dataset(f"{project}.{dataset}")
    raw.location = location
    raw.description = "Course source data, loaded from data/*.parquet. Read-only for students."
    client.create_dataset(raw, exists_ok=True)

    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.PARQUET,
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
    )
    for parquet in parquet_files:
        table_id = f"{project}.{dataset}.{parquet.stem}"
        with parquet.open("rb") as f:
            client.load_table_from_file(f, table_id, job_config=job_config).result()
        print(f"Loaded {table_id} ({client.get_table(table_id).num_rows} rows)")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(
        description="Load data/*.parquet into the raw dataset of a BigQuery project."
    )
    parser.add_argument("--project", "-p", required=True, help="GCP project ID")
    parser.add_argument("--location", "-l", default="EU", help="Dataset location. Default: EU")
    args = parser.parse_args()
    load_raw(args.project, args.location)
