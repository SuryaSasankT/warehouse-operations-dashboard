-- Row counts, date coverage and data-quality checks, as of {as_of}
WITH oi AS (SELECT * FROM `{source}.order_items`),
     inv AS (SELECT * FROM `{source}.inventory_items`)
SELECT 'inventory items' AS item, COUNT(*) AS n FROM inv
UNION ALL SELECT 'inventory items received after the as-of date', COUNTIF(created_at > TIMESTAMP '{as_of}') FROM inv
UNION ALL SELECT 'inventory items sold', COUNTIF(sold_at IS NOT NULL) FROM inv
UNION ALL SELECT 'inventory items sold after the as-of date', COUNTIF(sold_at > TIMESTAMP '{as_of}') FROM inv
UNION ALL SELECT 'inventory items sold before they were received', COUNTIF(sold_at < created_at) FROM inv
UNION ALL SELECT 'order lines', COUNT(*) FROM oi
UNION ALL SELECT 'order lines shipped before they were ordered', COUNTIF(shipped_at < created_at) FROM oi
UNION ALL SELECT 'order lines delivered before they were shipped', COUNTIF(delivered_at < shipped_at) FROM oi
UNION ALL SELECT 'order lines with a timestamp after the as-of date',
    COUNTIF(GREATEST(created_at, IFNULL(shipped_at, created_at), IFNULL(delivered_at, created_at)) > TIMESTAMP '{as_of}') FROM oi
UNION ALL SELECT 'order lines whose inventory item is marked sold',
    COUNTIF(inv.sold_at IS NOT NULL) FROM oi JOIN inv ON inv.id = oi.inventory_item_id
UNION ALL SELECT 'order lines whose inventory item was received after the order',
    COUNTIF(inv.created_at > oi.created_at) FROM oi JOIN inv ON inv.id = oi.inventory_item_id
