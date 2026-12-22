"""Run every query in sql/ against BigQuery and save the result to extracts/<name>.csv.

    export GOOGLE_CLOUD_PROJECT=your-project-id
    gcloud auth application-default login
    python -m warehouse.extract            # or: python -m warehouse.extract --print 02_dc_summary
"""
from __future__ import annotations

import argparse

from . import config


def render(name: str, as_of: str = config.AS_OF) -> str:
    text = (config.SQL / f"{name}.sql").read_text(encoding="utf-8")
    return text.replace("{source}", config.SOURCE).replace("{as_of}", as_of)


def names() -> list[str]:
    return sorted(p.stem for p in config.SQL.glob("*.sql"))


def run_all() -> None:
    from google.cloud import bigquery

    if not config.PROJECT:
        raise SystemExit("set GOOGLE_CLOUD_PROJECT to your Google Cloud project id")
    client = bigquery.Client(project=config.PROJECT)
    config.EXTRACTS.mkdir(exist_ok=True)
    for name in names():
        df = client.query(render(name), location="US").to_dataframe()
        df.to_csv(config.EXTRACTS / f"{name}.csv", index=False)
        print(f"{name}: {len(df)} rows")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--print", dest="show", help="print one rendered query instead of running them")
    args = ap.parse_args()
    if args.show:
        print(render(args.show))
    else:
        run_all()
