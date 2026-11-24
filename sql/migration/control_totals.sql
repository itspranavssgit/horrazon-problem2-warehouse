-- Before migration: legacy value is row-level and spend is repeated per campaign/day.
SELECT count(*) legacy_rows,
 sum(ad_spend::numeric) naive_repeated_spend,
 sum(order_total::numeric) legacy_gross_order_value,
 sum(order_total::numeric) FILTER (WHERE lower(order_status) NOT IN ('cancelled','returned')) legacy_non_cancelled_value
FROM legacy_stage WHERE ad_spend ~ '^\d+(\.\d+)?$' AND order_total ~ '^\d+(\.\d+)?$';
-- After migration: daily spend is one value per campaign/day; gross and net item revenue are separate.
SELECT (SELECT count(*) FROM daily_ad_spend) campaign_days,
 (SELECT sum(spend) FROM daily_ad_spend) deduplicated_spend,
 (SELECT count(*) FROM orders) migrated_orders,
 (SELECT sum(qty*unit_price*(1+gst_rate/100)) FROM order_item) migrated_gross_item_value,
 (SELECT sum(qty*unit_price*(1+gst_rate/100)) FROM order_item oi JOIN orders o USING(order_id) WHERE o.status NOT IN ('cancelled','returned')) migrated_net_order_value,
 (SELECT count(*) FROM migration_reject) rejected_rows;
-- Spend totals intentionally differ: the legacy sum counts repeated daily spend once per raw row;
-- MAX per campaign-day is the best-effort recovery. Order-value comparisons also differ because
-- invalid orders are rejected, item values are rebuilt from quantity/price/GST, and net excludes cancelled/returned orders.
