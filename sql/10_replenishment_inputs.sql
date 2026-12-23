-- Demand, receipts and stock per distribution centre and category, for a replenishment check at {as_of}
-- Demand window: the six full calendar months before the month of the cut-off.
WITH params AS (
  SELECT DATE_TRUNC(DATE(TIMESTAMP '{as_of}'), MONTH) AS window_end,
         DATE_SUB(DATE_TRUNC(DATE(TIMESTAMP '{as_of}'), MONTH), INTERVAL 6 MONTH) AS window_start
), inv AS (
  SELECT product_distribution_center_id AS dc_id, product_category AS category, created_at, cost,
         IF(sold_at <= TIMESTAMP '{as_of}', sold_at, NULL) AS sold_at
  FROM `{source}.inventory_items`
  WHERE created_at <= TIMESTAMP '{as_of}'
), months AS (
  SELECT m FROM params, UNNEST(GENERATE_DATE_ARRAY(window_start, DATE_SUB(window_end, INTERVAL 1 MONTH), INTERVAL 1 MONTH)) AS m
), keys AS (
  SELECT DISTINCT dc_id, category FROM inv
), sold_monthly AS (
  SELECT dc_id, category, DATE_TRUNC(DATE(sold_at), MONTH) AS m, COUNT(*) AS units
  FROM inv, params WHERE DATE(sold_at) >= window_start AND DATE(sold_at) < window_end GROUP BY 1, 2, 3
), demand AS (
  SELECT k.dc_id, k.category,
         AVG(IFNULL(s.units, 0)) AS avg_monthly_demand,
         STDDEV_SAMP(IFNULL(s.units, 0)) AS sd_monthly_demand,
         SUM(IFNULL(s.units, 0)) AS units_sold_window
  FROM keys k CROSS JOIN months LEFT JOIN sold_monthly s ON s.dc_id = k.dc_id AND s.category = k.category AND s.m = months.m
  GROUP BY 1, 2
), stock AS (
  SELECT dc_id, category,
         COUNTIF(DATE(created_at) >= window_start AND DATE(created_at) < window_end) AS units_received_window,
         COUNTIF(sold_at IS NULL) AS units_on_hand,
         ROUND(SUM(IF(sold_at IS NULL, cost, 0)), 2) AS on_hand_cost
  FROM inv CROSS JOIN params GROUP BY 1, 2
)
SELECT dc_id, category, units_sold_window, units_received_window,
       ROUND(avg_monthly_demand, 3) AS avg_monthly_demand, ROUND(sd_monthly_demand, 3) AS sd_monthly_demand,
       units_on_hand, on_hand_cost
FROM demand JOIN stock USING (dc_id, category)
ORDER BY dc_id, category
