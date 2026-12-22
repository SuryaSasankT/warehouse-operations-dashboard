-- Order-line status mix per distribution centre, up to {as_of}
SELECT p.distribution_center_id AS dc_id, oi.status, COUNT(*) AS lines
FROM `{source}.order_items` oi JOIN `{source}.products` p ON p.id = oi.product_id
WHERE oi.created_at <= TIMESTAMP '{as_of}'
GROUP BY 1, 2
ORDER BY 1, 2
