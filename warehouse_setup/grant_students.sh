#!/usr/bin/env bash
# Give every student in a CSV access to the course BigQuery project:
#   - roles/bigquery.user on the project: run queries and create their own dbt_* datasets
#   - roles/bigquery.dataViewer on the raw dataset: read the course data
# Students can see that other datasets exist, but can't read or write them.
#
# Usage:   ./warehouse_setup/grant_students.sh <project-id> [students.csv]
# CSV:     name,google_email,github_user   (see students.example.csv)
# Re-run it whenever someone joins late; existing grants are left as they are.
set -euo pipefail

project="${1:?usage: grant_students.sh <project-id> [students.csv]}"
csv="${2:-warehouse_setup/students.csv}"
location="${LOCATION:-EU}"

grantees=()
while IFS=, read -r name email github_user || [[ -n "$name" ]]; do
  email="$(echo "$email" | tr -d '[:space:]')"
  [[ "$name" == "name" || -z "$email" ]] && continue
  gcloud projects add-iam-policy-binding "$project" \
    --member="user:$email" --role="roles/bigquery.user" \
    --condition=None --quiet > /dev/null
  grantees+=("\"user:$email\"")
  echo "bigquery.user -> $email ($name)"
done < "$csv"

if [[ ${#grantees[@]} -eq 0 ]]; then
  echo "No students found in $csv" >&2
  exit 1
fi

bq query --project_id="$project" --location="$location" --use_legacy_sql=false \
  "grant \`roles/bigquery.dataViewer\` on schema \`$project.raw\` to $(IFS=,; echo "${grantees[*]}")" > /dev/null
echo "bigquery.dataViewer on $project.raw -> ${#grantees[@]} students"
