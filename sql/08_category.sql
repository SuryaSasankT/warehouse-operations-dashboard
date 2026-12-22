-- Stock flow and returns per product category, up to {as_of}
WITH inv AS (
  SELECT product_category AS category, created_at, cost,
         IF(sold_at <= TIMESTAMP '{as_of}', sold_at, NULL) AS sold_at
  FROM `{source}.inventory_items` WHERE created_at <= TIMESTAMP '{as_of}'
), stock AS (
  SELECT category, COUNT(*) AS units_received, COUNTIF(sold_at IS NOT NULL) AS units_sold,
         COUNTIF(sold_at IS NULL) AS units_on_hand, ROUND(SUM(IF(sold_at IS NULL, cost, 0)), 0) AS on_hand_cost,
         APPROX_QUANTILES(TIMESTAMP_DIFF(sold_at, created_at, HOUR) / 24, 100)[OFFSET(50)] AS median_days_to_sell
  FROM inv GROUP BY category
), rets AS (
  SELECT p.category, COUNTIF(oi.status IN ('Complete', 'Returned')) AS delivered_lines,
         COUNTIF(oi.status = 'Returned') AS returned_lines
  FROM `{source}.order_items` oi JOIN `{source}.products` p ON p.id = oi.product_id
  WHERE oi.created_at <= TIMESTAMP '{as_of}' GROUP BY 1
)
SELECT category, units_received, units_sold, units_on_hand, on_hand_cost,
       ROUND(SAFE_DIVIDE(units_sold, units_received), 4) AS sell_through, median_days_to_sell,
       delivered_lines, returned_lines, ROUND(SAFE_DIVIDE(returned_lines, delivered_lines), 4) AS return_rate
FROM stock LEFT JOIN rets USING (category)
ORDER BY on_hand_cost DESC
