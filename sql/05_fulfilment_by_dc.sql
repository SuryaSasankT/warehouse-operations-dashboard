-- Order-line fulfilment speed per distribution centre (the product's home DC), up to {as_of}
-- Only lines with timestamps in the right order count towards the speed measures.
WITH lines AS (
  SELECT p.distribution_center_id AS dc_id, oi.created_at, oi.shipped_at, oi.delivered_at,
         TIMESTAMP_DIFF(oi.shipped_at, oi.created_at, MINUTE) / 60 AS hours_to_ship,
         TIMESTAMP_DIFF(oi.delivered_at, oi.shipped_at, MINUTE) / 1440 AS transit_days
  FROM `{source}.order_items` oi JOIN `{source}.products` p ON p.id = oi.product_id
  WHERE oi.created_at <= TIMESTAMP '{as_of}'
), flagged AS (
  SELECT *,
         shipped_at IS NOT NULL AND shipped_at >= created_at AND shipped_at <= TIMESTAMP '{as_of}'
           AND (delivered_at IS NULL OR (delivered_at >= shipped_at AND delivered_at <= TIMESTAMP '{as_of}')) AS valid
  FROM lines
)
SELECT dc_id,
       COUNT(*) AS order_lines,
       COUNTIF(valid) AS shipped_lines_valid,
       APPROX_QUANTILES(IF(valid, hours_to_ship, NULL), 100)[OFFSET(50)] AS p50_hours_to_ship,
       APPROX_QUANTILES(IF(valid, hours_to_ship, NULL), 100)[OFFSET(90)] AS p90_hours_to_ship,
       ROUND(SAFE_DIVIDE(COUNTIF(valid AND hours_to_ship <= 24), COUNTIF(valid)), 4) AS shipped_within_24h,
       APPROX_QUANTILES(IF(valid, transit_days, NULL), 100)[OFFSET(50)] AS p50_transit_days,
       APPROX_QUANTILES(IF(valid, transit_days, NULL), 100)[OFFSET(90)] AS p90_transit_days
FROM flagged
GROUP BY dc_id
ORDER BY dc_id
