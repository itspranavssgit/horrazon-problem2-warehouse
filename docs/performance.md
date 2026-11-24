# Performance check and EXPLAIN evidence

Measured on PostgreSQL 16.14 with the deterministic 50,000-row fixture. The two probes below limit the outer source to the first 250 records so the no-index baseline stays bounded; both before and after plans use the same SQL and dataset. Full query definitions remain in `sql/queries/queries.sql`.

```sh
psql "$DATABASE_URL" -c 'ANALYZE'
psql "$DATABASE_URL" -c "EXPLAIN (ANALYZE, BUFFERS) SELECT l.lead_pk FROM lead l LEFT JOIN LATERAL (SELECT true AS has_order FROM orders o WHERE o.customer_id=l.customer_id AND o.ordered_at>=l.created_at AND o.ordered_at<l.created_at+interval '14 days' AND o.status NOT IN ('cancelled','returned') LIMIT 1) converted ON true WHERE l.source_legacy_id<=5"
psql "$DATABASE_URL" -c "EXPLAIN (ANALYZE, BUFFERS) SELECT o.order_id,a.campaign_id FROM orders o LEFT JOIN LATERAL (SELECT l.campaign_id FROM lead l WHERE l.customer_id=o.customer_id AND l.created_at<o.ordered_at ORDER BY l.created_at DESC,l.lead_id LIMIT 1) a ON true WHERE o.source_legacy_id<=250"
psql "$DATABASE_URL" -f sql/schema/indexes.sql
psql "$DATABASE_URL" -c 'ANALYZE'
# Repeat the same two EXPLAIN commands and save the output.
```

Full captured plans are in [explain-before.txt](explain-before.txt) and [explain-after.txt](explain-after.txt).

| Probe | Before | After | What changed |
|---|---:|---:|---|
| 14-day conversion lookup | 4.915 ms | 0.068 ms | Hash semi join became a nested-loop semi join with an index-only lookup on `(customer_id, ordered_at)`. |
| Latest-lead attribution | 240.828 ms | 0.462 ms | Repeated sequential scans and sorts of leads became an index-only lookup on `(customer_id, created_at)` with a small incremental sort. |

Timing is from one local run and is illustrative; cache state, PostgreSQL version and data size affect timings. The plan shape and buffer counts are more useful than exact elapsed time. An index on `orders.status` alone would not help much: it has few values and low selectivity, while these lookups are keyed by customer and time.
