# Warehouse Operations Dashboard

A warehouse operations dashboard for a 10-site US distribution network, built on BigQuery. It answers the questions a warehouse or inventory manager asks every week:

- How much stock do we hold, where, and how old is it?
- Are receipts in line with demand?
- How fast do we ship?
- What gets cancelled or returned?

**Status:** data extraction and exploratory analysis done. The dashboard steps are listed under [Roadmap](#roadmap).

> **The data is synthetic.** It comes from Google's public `thelook_ecommerce` dataset, which Google generates to demonstrate BigQuery and Looker. It is well suited to building and testing dashboard logic, but its patterns are not evidence about real warehouses. The analysis points out where the data looks generated.

## First findings (exploratory analysis)

| Measure | Value, 21 Dec 2026 |
|---|---|
| Units received since 2019 | 488,565 |
| Units sold | 177,498 (36% sell-through) |
| Units on hand | 311,067, worth $8.91M at cost |
| On-hand units more than a year old | 85% |
| Median order-to-ship time | 34 hours (36% within 24 hours) |
| Median transit time | 2.5 days |
| Order lines cancelled | 15% |
| Delivered lines returned | 29% |

1. **The network is heavily overstocked.** Receipts have exceeded sales every month since 2020, so stock keeps building up. This is the main improvement target: replenishment that follows demand, and clearance of stock older than a year.
2. **Demand is growing fast.** Monthly order lines rose from 261 in Jan 2020 to 7,963 in Nov 2026.
3. **Stock value is concentrated.** Houston, Memphis and Chicago hold 40% of it. By category, jeans and outerwear hold the most.
4. **Timestamps need validity rules.**
   - One order line in five is recorded as shipped before it was ordered.
   - Order lines don't link reliably to inventory units.
   - Every timing measure therefore filters on valid timestamp order, and stock measures use the inventory table alone.
5. **The distribution centres perform identically.** Sell-through, days to sell, ship time and status mix all match within about one percentage point. That is a sign of generated data, so differences between centres here reflect size only.

![Units received and sold per month](results/figures/monthly_received_vs_sold.png)

![Stock age](results/figures/stock_age.png)

The full analysis is in [`notebooks/01_eda.ipynb`](notebooks/01_eda.ipynb).

## Roadmap

| Step | What | Tools |
|---|---|---|
| 1. Extraction and exploratory analysis | Nine SQL extracts with a fixed cut-off date, data-quality checks, first findings | BigQuery, Jupyter |
| 2. View layer | BigQuery views that apply the validity rules once: stock position by day and site, fulfilment lines, returns | BigQuery SQL |
| 3. Dashboard | Network overview, distribution-centre drill-down, stock age, fulfilment speed, cancellations and returns | Tableau Public |
| 4. Replenishment check | Demand-based reorder points per category and site, compared with actual receipts to size the overstock | Jupyter |
| 5. Alerts | Weekly flags for sites or categories with rising stock age or return rate | BigQuery scheduled queries |

## How the extracts work

- **One question per query.** Each file in [`sql/`](sql) answers one question.
- **Fixed cut-off.** Google refreshes the dataset continuously, and some timestamps run a few days into the future. Every query is therefore cut off at a fixed moment, 21 Dec 2026 00:00 UTC (`WAREHOUSE_AS_OF`).
- **Committed results.** The query results are saved in [`extracts/`](extracts), so the notebook runs without a Google Cloud account.

| Extract | Answers |
|---|---|
| `01_data_quality` | Row counts and timestamp checks |
| `02_dc_summary` | Receipts, sales, stock on hand and sell-through per distribution centre |
| `03_flow_by_year` | Receipts and sales per centre and year |
| `04_monthly_flow` | Network receipts, sales, order lines, cancellations and returns per month |
| `05_fulfilment_by_dc` | Order-to-ship and transit times per centre, valid timestamps only |
| `06_ship_time_histogram` | Order-to-ship time in 6-hour bins, including invalid lines |
| `07_status_by_dc` | Order-line status mix per centre |
| `08_category` | Stock, sell-through and return rate per product category |
| `09_stock_aging` | Stock on hand per centre and age band |

## Run it

```bash
python -m venv .venv
source .venv/bin/activate              # Windows: .venv\Scripts\activate
pip install -r requirements.txt
pytest -q                              # checks the extracts agree with each other
jupyter lab notebooks/
```

To rerun the extracts against BigQuery, you need a Google Cloud project with BigQuery enabled; the free sandbox is enough.

```bash
gcloud auth application-default login
export GOOGLE_CLOUD_PROJECT=your-project-id
python -m warehouse.extract                       # rewrites extracts/*.csv
python -m warehouse.extract --print 02_dc_summary # shows one query with the cut-off filled in
```

## Data

**Source:** `bigquery-public-data.thelook_ecommerce`, a synthetic online clothing store published by Google in the BigQuery public datasets programme. The tables used are `inventory_items`, `order_items`, `products` and `distribution_centers`.

## License

Code: MIT, see [LICENSE](LICENSE). The dataset belongs to Google and is used under the terms of the BigQuery public datasets programme.
