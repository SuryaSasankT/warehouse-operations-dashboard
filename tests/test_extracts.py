"""Consistency checks across the committed extracts, and checks on query rendering."""
import re

import pytest

from warehouse import config, load
from warehouse.extract import names, render


def test_every_query_has_an_extract():
    assert names() == sorted(p.stem for p in config.EXTRACTS.glob("*.csv"))


@pytest.mark.parametrize("name", names())
def test_render_fills_every_placeholder(name):
    sql = render(name)
    assert "{" not in sql and "}" not in sql
    assert config.SOURCE in sql
    assert re.search(r"TIMESTAMP '\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}'", sql) or "as_of" not in (config.SQL / f"{name}.sql").read_text()


def test_stock_totals_agree():
    dc = load.read("02_dc_summary")
    assert (dc.units_received == dc.units_sold + dc.units_on_hand).all()
    assert load.read("03_flow_by_year").units_received.sum() == dc.units_received.sum()
    assert load.read("04_monthly_flow").units_sold.sum() == dc.units_sold.sum()
    assert load.read("08_category").units_on_hand.sum() == dc.units_on_hand.sum()
    aging = load.read("09_stock_aging").groupby("dc_id").units.sum()
    assert (aging.values == dc.set_index("dc_id").units_on_hand.loc[aging.index].values).all()


def test_order_lines_agree():
    lines = load.read("07_status_by_dc").lines.sum()
    assert load.read("05_fulfilment_by_dc").order_lines.sum() == lines
    assert load.read("04_monthly_flow").order_lines.sum() == lines


def test_replenishment_inputs_agree():
    rep = load.read("10_replenishment_inputs")
    dc = load.read("02_dc_summary")
    assert rep.units_on_hand.sum() == dc.units_on_hand.sum()
    assert abs(rep.on_hand_cost.sum() - dc.on_hand_cost.sum()) < 10   # per-cell rounding to cents vs whole dollars
    window = load.read("04_monthly_flow").query("'2026-06-01' <= month < '2026-12-01'")
    assert rep.units_sold_window.sum() == window.units_sold.sum()
    assert rep.units_received_window.sum() == window.units_received.sum()
    assert (rep.avg_monthly_demand * 6 - rep.units_sold_window).abs().max() < 0.01
