-- Network-wide units received and sold, and order lines placed, per month up to {as_of}
WITH received AS (
  SELECT DATE_TRUNC(DATE(created_at), MONTH) AS month, COUNT(*) AS units_received
  FROM `{source}.inventory_items` WHERE created_at <= TIMESTAMP '{as_of}' GROUP BY 1
), sold AS (
  SELECT DATE_TRUNC(DATE(sold_at), MONTH) AS month, COUNT(*) AS units_sold
  FROM `{source}.inventory_items` WHERE sold_at <= TIMESTAMP '{as_of}' GROUP BY 1
), lines AS (
  SELECT DATE_TRUNC(DATE(created_at), MONTH) AS month, COUNT(*) AS order_lines,
         COUNTIF(status = 'Cancelled') AS cancelled_lines, COUNTIF(status = 'Returned') AS returned_lines
  FROM `{source}.order_items` WHERE created_at <= TIMESTAMP '{as_of}' GROUP BY 1
)
SELECT month, IFNULL(units_received, 0) AS units_received, IFNULL(units_sold, 0) AS units_sold,
       IFNULL(order_lines, 0) AS order_lines, IFNULL(cancelled_lines, 0) AS cancelled_lines,
       IFNULL(returned_lines, 0) AS returned_lines
FROM received FULL JOIN sold USING (month) FULL JOIN lines USING (month)
ORDER BY month
