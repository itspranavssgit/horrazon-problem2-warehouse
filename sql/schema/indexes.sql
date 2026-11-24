-- Index for latest prior customer lead (queries 4 and 8).
CREATE INDEX IF NOT EXISTS lead_customer_created_idx ON lead(customer_id,created_at DESC) INCLUDE(campaign_id,lead_id);
-- Index for 14-day conversion checks (query 3); ordered_at bounds narrow candidate orders.
CREATE INDEX IF NOT EXISTS orders_customer_time_idx ON orders(customer_id,ordered_at) INCLUDE(status);
