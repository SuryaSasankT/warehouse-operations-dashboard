-- Distribution of order-to-ship time in 6-hour bins, including lines recorded as shipped before ordering
SELECT CAST(FLOOR(TIMESTAMP_DIFF(shipped_at, created_at, MINUTE) / 360) * 6 AS INT64) AS bin_start_hours,
       COUNT(*) AS lines
FROM `{source}.order_items`
WHERE shipped_at IS NOT NULL AND shipped_at <= TIMESTAMP '{as_of}'
GROUP BY 1
ORDER BY 1
