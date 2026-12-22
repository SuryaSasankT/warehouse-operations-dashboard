-- Units on hand at {as_of} by distribution centre and age band
SELECT product_distribution_center_id AS dc_id,
       CASE WHEN age_days <= 30 THEN '0-30' WHEN age_days <= 90 THEN '31-90' WHEN age_days <= 180 THEN '91-180'
            WHEN age_days <= 365 THEN '181-365' ELSE '365+' END AS age_band,
       COUNT(*) AS units, ROUND(SUM(cost), 0) AS cost
FROM (
  SELECT product_distribution_center_id, cost, TIMESTAMP_DIFF(TIMESTAMP '{as_of}', created_at, HOUR) / 24 AS age_days
  FROM `{source}.inventory_items`
  WHERE created_at <= TIMESTAMP '{as_of}' AND (sold_at IS NULL OR sold_at > TIMESTAMP '{as_of}')
)
GROUP BY 1, 2
ORDER BY 1, 2
