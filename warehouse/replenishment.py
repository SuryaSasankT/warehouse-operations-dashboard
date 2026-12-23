"""Periodic-review (order-up-to) replenishment check.

Each distribution centre and category is reviewed once per period. Stock is topped up to an
order-up-to level S that covers expected demand over the review period plus the supplier lead
time, plus safety stock for demand variation:

    S = d * (L + R) + z * sigma * sqrt(L + R)

d and sigma are the mean and standard deviation of monthly demand, L is the lead time and R the
review period, both in months, and z is the standard-normal quantile of the target service level
(the chance of not running out during a cycle).
"""
from __future__ import annotations

from statistics import NormalDist

import numpy as np
import pandas as pd


def z_value(service_level: float) -> float:
    if not 0.5 <= service_level < 1:
        raise ValueError("service level must be in [0.5, 1)")
    return NormalDist().inv_cdf(service_level)


def order_up_to(demand: pd.Series, sd: pd.Series, lead_months: float, review_months: float = 1.0,
                service_level: float = 0.95) -> pd.Series:
    horizon = lead_months + review_months
    return demand * horizon + z_value(service_level) * sd.fillna(0) * np.sqrt(horizon)


def assess(inputs: pd.DataFrame, lead_months: float = 1.0, review_months: float = 1.0,
           service_level: float = 0.95, demand_factor: float = 1.0) -> pd.DataFrame:
    """Add target stock, excess units and excess cost to the replenishment inputs.

    demand_factor scales demand and its spread, for growth scenarios.
    """
    out = inputs.copy()
    d = out["avg_monthly_demand"] * demand_factor
    sd = out["sd_monthly_demand"] * demand_factor
    out["target_units"] = order_up_to(d, sd, lead_months, review_months, service_level)
    out["excess_units"] = (out["units_on_hand"] - out["target_units"]).clip(lower=0)
    unit_cost = (out["on_hand_cost"] / out["units_on_hand"]).where(out["units_on_hand"] > 0, 0)
    out["excess_cost"] = out["excess_units"] * unit_cost
    out["months_of_cover"] = (out["units_on_hand"] / d).where(d > 0, np.inf)
    out["months_to_target_without_receipts"] = (out["excess_units"] / d).where(d > 0, np.inf)
    out["receipts_per_unit_sold"] = (out["units_received_window"] / out["units_sold_window"]).where(
        out["units_sold_window"] > 0, np.nan)
    return out
