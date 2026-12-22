"""Settings for the BigQuery extracts."""
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SQL = ROOT / "sql"
EXTRACTS = ROOT / "extracts"
FIGURES = ROOT / "results" / "figures"

SOURCE = "bigquery-public-data.thelook_ecommerce"
# Google refreshes this dataset continuously and some timestamps run a few days into the future,
# so every query is cut off at a fixed moment. The committed extracts use this value.
AS_OF = os.environ.get("WAREHOUSE_AS_OF", "2026-12-21 00:00:00")
PROJECT = os.environ.get("GOOGLE_CLOUD_PROJECT")   # your own project; queries are billed to it (free tier is enough)
