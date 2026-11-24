# Problem 2: The Marketing Warehouse

## 1. Overview

This project audits a spreadsheet-era marketing and sales table using deterministic synthetic data. It reshapes ads, CRM, product and order facts into a constrained PostgreSQL model. A repeatable migration cleans what it can and records rejected rows. Eight analytical SQL queries cover funnel, attribution, category revenue and unit economics. A feature export creates a time-split lead dataset without using future order information.

## 2. Architecture

See [the ERD](docs/erd.md). Measured migration totals are in [migration-results.md](docs/migration-results.md), and the before/after query plans are in [performance.md](docs/performance.md). The checked-in model table contains fictional generated data only. The pipeline is `generator → legacy_stage → audit → normalized model + migration_reject → reporting queries / ML feature CSV`. The stage preserves source strings so invalid values can be measured before casting.

Normalization: **1NF** separates packed category paths into parent-linked category rows and order lines into individual items. **2NF** puts campaign-day spend in its own fact keyed by `(campaign_id, spend_date)` rather than repeating it with orders. **3NF** stores customer, campaign, product and category attributes once, with dependent facts referencing their keys.

## 3. How to run it

Requires Python 3.9+, PostgreSQL 15+, `psql`, and a disposable database. From this directory:

```sh
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
createdb warehouse
export DATABASE_URL='postgresql:///warehouse'
python src/generate_data.py --rows 50000 --output data/legacy.csv --seed 42
psql "$DATABASE_URL" -f sql/schema/schema.sql
psql "$DATABASE_URL" -c "\\copy legacy_stage FROM 'data/legacy.csv' CSV HEADER"
psql "$DATABASE_URL" -f sql/audit/audit.sql
psql "$DATABASE_URL" -f sql/migration/migrate.sql
psql "$DATABASE_URL" -f sql/migration/control_totals.sql
psql "$DATABASE_URL" -f sql/schema/indexes.sql
psql "$DATABASE_URL" -c 'ANALYZE'
psql "$DATABASE_URL" -f sql/queries/queries.sql
python ml/build_dataset.py --cutoff 2026-07-01T00:00:00+05:30 --observed-through 2026-11-11T23:59:59+05:30 --output ml/lead_features.csv
```

The migration is repeatable: rerun it against the same `legacy_stage` to rebuild normalized tables and rejects. If reloading the generated CSV, first run `psql "$DATABASE_URL" -c 'TRUNCATE legacy_stage'` to avoid appending duplicate staging rows. The generator outputs fictional data only.

## 4. How to run the tests

Run the integration suite against the migrated disposable database with `DATABASE_URL` set:

```sh
python3 -m unittest discover -s tests -v
```

It checks control counts, duplicate-phone retention, all eight query statements, and the ML export. The suite uses the 50,000-row fixture and runs the reporting queries; use a disposable database.

## 5. Audit findings

The generator introduces reproducible defects; the proving SQL is in `sql/audit/audit.sql`.

| Finding | Business impact |
|---|---|
| Dates and event times are text, including malformed dates | Date filters and time cohorts are unreliable. |
| Impressions, clicks, quantity, and GST are text | Arithmetic needs unsafe casts and fails on malformed values. |
| Clicks can exceed impressions | CTR can exceed 100% and mislead budget decisions. |
| Lead identifiers can be missing and are not unique | Customer journeys cannot be reliably joined or deduplicated. |
| Platform aliases vary in capitalization/name | Platform totals fragment across labels. |
| Campaign-day spend repeats across lead/order rows | Summing raw rows inflates spend and understates ROAS. |
| Category hierarchy is packed in one string and separators vary | Category rollups are brittle. |
| Invalid email values are accepted | Outreach and identity resolution fail. |

## 6. Design decisions

- Money uses PostgreSQL `NUMERIC`; binary floating point was rejected because it rounds decimal currency.
- Ad spend is one campaign/date fact. The migration takes `MAX` across repeated source records as a best-effort recovered daily value; the source has no independent spend key, so the exact intended amount cannot be proven from repetitions alone.
- Campaigns are platform-scoped. Platform spelling variants are mapped to a canonical label before load.
- Customer identity uses normalized phone where present. Phone-less order rows cannot satisfy the model's customer FK and are rejected; a real source customer ID would be preferable.
- Attribution selects the most recent lead for a customer strictly before order time; ties break on lead ID. Orders without a prior lead remain present in the attribution query as Unattributed.
- Net revenue is item quantity × unit price × (1 + item GST rate), excluding cancelled and returned orders. Pending orders remain included under the brief's net-revenue rule (exclude cancelled and returned); production metrics should confirm this treatment.
- `lead_pk` is the warehouse key; `lead_id` is retained as a source attribute and may repeat. This preserves duplicate source rows for deduplication analysis.

## 7. Assumptions

- Timestamps generated with `+05:30` are India Standard Time and stored as `timestamptz`; date-only order records are assigned noon IST because their time is unavailable.
- Synthetic `ad_spend` repeated in rows for one campaign-day represents a duplicated daily total; `MAX` is the chosen recovery rule.
- The newest lead is attributed even if it is a duplicate contact record, as required by the stated last-lead rule.
- GST is extracted from the row's GST text and stored per item; invalid GST rows are rejected rather than silently coerced.
- A lead converts if a non-cancelled/non-returned order occurs in `[lead time, lead time + 14 days)`.

## 8. Known limits and next steps

- SQL migration is a teaching example, not a hardened production ETL: malformed rows outside the defined reject checks can still need manual review, and duplicate order lines are simplified to one item per order.
- The legacy table has no trustworthy spend grain, customer key, order-item key, or source update timestamp.
- Category name uniqueness under a parent is constrained; normalization handles only the first three hierarchy levels in the sample migration.
- The ML extraction keeps the earliest lead per phone and excludes leads without a complete 14-day observation window, using the supplied observed-through timestamp.
- The checked-in EXPLAIN ANALYZE plans are measured on PostgreSQL 16.14 and a bounded 250-row outer sample; full query latency depends on version, data distribution and statistics.
- Next: add a staging-quality quarantine before casts, use a durable source customer ID and line-item IDs, benchmark million-row data, and record the requested five-minute walkthrough video.

## Deliverables

- SQL schema, audit, migration and eight queries: `sql/`
- Synthetic generator: `src/generate_data.py`
- ML feature export, checked-in fictional feature CSV, and data dictionary: `ml/`
- Measured control totals and query plans: `docs/migration-results.md`, `docs/performance.md`
- ERD and performance capture guide: `docs/`
- The requested five-minute video is the only deliverable not included; record audit findings, ERD, live plan comparison and leakage controls.
