import math

import pandas as pd
import pytest

from warehouse.replenishment import assess, order_up_to, z_value


def frame():
    return pd.DataFrame({
        "dc_id": [1, 1], "category": ["A", "B"],
        "units_sold_window": [600, 0], "units_received_window": [900, 10],
        "avg_monthly_demand": [100.0, 0.0], "sd_monthly_demand": [20.0, 0.0],
        "units_on_hand": [1000, 50], "on_hand_cost": [10000.0, 250.0],
    })


def test_z_value():
    assert z_value(0.95) == pytest.approx(1.6449, abs=1e-4)
    with pytest.raises(ValueError):
        z_value(1.0)


def test_order_up_to_formula():
    s = order_up_to(pd.Series([100.0]), pd.Series([20.0]), lead_months=1, review_months=1, service_level=0.95)
    assert s.iloc[0] == pytest.approx(200 + 1.6449 * 20 * math.sqrt(2), abs=0.01)


def test_assess_excess_and_cover():
    out = assess(frame()).set_index("category")
    target = 200 + 1.6449 * 20 * math.sqrt(2)
    assert out.loc["A", "excess_units"] == pytest.approx(1000 - target, abs=0.01)
    assert out.loc["A", "excess_cost"] == pytest.approx((1000 - target) * 10, abs=0.1)
    assert out.loc["A", "months_of_cover"] == pytest.approx(10)
    assert out.loc["A", "receipts_per_unit_sold"] == pytest.approx(1.5)
    assert out.loc["B", "excess_units"] == 50 and math.isinf(out.loc["B", "months_of_cover"])


def test_more_demand_means_less_excess():
    base = assess(frame()).excess_units.sum()
    grown = assess(frame(), demand_factor=1.3).excess_units.sum()
    assert grown < base
