"""Read the committed BigQuery extracts with readable names and types."""
from __future__ import annotations

import pandas as pd

from . import config

AGE_BANDS = ["0-30", "31-90", "91-180", "181-365", "365+"]
SHORT_NAMES = {"Port Authority of New York/New Jersey NY/NJ": "New York/New Jersey"}


def read(name: str) -> pd.DataFrame:
    df = pd.read_csv(config.EXTRACTS / f"{name}.csv")
    if "month" in df:
        df["month"] = pd.to_datetime(df["month"])
    if "age_band" in df:
        df["age_band"] = pd.Categorical(df["age_band"], AGE_BANDS, ordered=True)
    return df


def dc_names() -> pd.Series:
    s = read("02_dc_summary").set_index("dc_id")["dc_name"]
    return s.replace(SHORT_NAMES)


def all_extracts() -> dict[str, pd.DataFrame]:
    return {p.stem: read(p.stem) for p in sorted(config.EXTRACTS.glob("*.csv"))}
