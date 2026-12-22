-- Units received and sold per distribution centre and year, up to {as_of}
WITH received AS (
  SELECT product_distribution_center_id AS dc_id, EXTRACT(YEAR FROM created_at) AS year, COUNT(*) AS units_received
  FROM `{source}.inventory_items` WHERE created_at <= TIMESTAMP '{as_of}' GROUP BY 1, 2
), sold AS (
  SELECT product_distribution_center_id AS dc_id, EXTRACT(YEAR FROM sold_at) AS year, COUNT(*) AS units_sold
  FROM `{source}.inventory_items` WHERE sold_at <= TIMESTAMP '{as_of}' GROUP BY 1, 2
)
SELECT dc_id, year, IFNULL(units_received, 0) AS units_received, IFNULL(units_sold, 0) AS units_sold
FROM received FULL JOIN sold USING (dc_id, year)
ORDER BY dc_id, year
