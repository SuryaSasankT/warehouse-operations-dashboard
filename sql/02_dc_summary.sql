-- One row per distribution centre: stock flow up to {as_of} and stock on hand at that moment
WITH inv AS (
  SELECT product_distribution_center_id AS dc_id, created_at, cost,
         IF(sold_at <= TIMESTAMP '{as_of}', sold_at, NULL) AS sold_at
  FROM `{source}.inventory_items`
  WHERE created_at <= TIMESTAMP '{as_of}'
)
SELECT dc.id AS dc_id, dc.name AS dc_name,
       COUNT(*) AS units_received,
       COUNTIF(inv.sold_at IS NOT NULL) AS units_sold,
       COUNTIF(inv.sold_at IS NULL) AS units_on_hand,
       ROUND(SUM(IF(inv.sold_at IS NULL, inv.cost, 0)), 0) AS on_hand_cost,
       ROUND(SAFE_DIVIDE(COUNTIF(inv.sold_at IS NOT NULL), COUNT(*)), 4) AS sell_through,
       APPROX_QUANTILES(TIMESTAMP_DIFF(inv.sold_at, inv.created_at, HOUR) / 24, 100)[OFFSET(50)] AS median_days_to_sell,
       ROUND(AVG(IF(inv.sold_at IS NULL, TIMESTAMP_DIFF(TIMESTAMP '{as_of}', inv.created_at, HOUR) / 24, NULL)), 1) AS avg_age_on_hand_days
FROM inv JOIN `{source}.distribution_centers` dc ON dc.id = inv.dc_id
GROUP BY dc_id, dc_name
ORDER BY dc_id
