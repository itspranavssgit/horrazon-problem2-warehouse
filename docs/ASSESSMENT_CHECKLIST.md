# Problem 2 assessment checklist

Track each item as not started, in progress, or complete. Do not mark work complete until it exists and has been independently checked.

## Audit and redesign

- [x] Generate approximately 50,000 synthetic legacy rows with valid fictional data only.
- [x] Identify at least six data/design defects; for each, write a proving SQL query and one sentence on business impact.
- [x] Model campaigns, daily ad spend, customers, leads, products, hierarchical categories, orders, and order items in 3NF.
- [x] Include primary/foreign keys and at least four constraint kinds: NOT NULL, UNIQUE, CHECK, and FOREIGN KEY.
- [x] Use NUMERIC for money, proper date/time types, and store GST rate on each order item.
- [x] Explain one design choice each for 1NF, 2NF, and 3NF; create an ERD.

## Migration and eight SQL queries

- [x] Migrate legacy data into the new model; route non-migratable rows to a reject table.
- [x] Compare row counts, total spend, and order value before/after; explain differences, including repeated spend.
- [x] Add a short comment to each required query explaining its purpose and approach.
- [x] Query 1: weekly campaign CTR and CPC, safely handling zero clicks.
- [x] Query 2: rank net revenue by campaign within platform using a window function.
- [x] Query 3: campaign funnel (leads, customers ordering within 14 days, conversion percentage).
- [x] Query 4: attribute each order to the customer's latest lead before the order; show unattributed orders.
- [x] Query 5: platform daily spend with running total and seven-day moving average, including no-spend days.
- [x] Query 6: duplicate leads by phone and different lead ID; retain earliest.
- [x] Query 7: net revenue rolled through category hierarchy using recursive CTE.
- [x] Query 8: monthly CAC and ROAS by campaign; new customer means first-ever order in that month.

## Performance and ML-ready data

- [x] Identify two slowest queries; capture EXPLAIN ANALYZE before and after one relevant index per query.
- [x] Explain plan changes in plain language and give one example of an index that would not help, with reason.
- [x] Build one ML row per lead to predict an order within 14 days; include at least six features known at lead time.
- [x] Use a date-based train/test cutoff and prevent future information leakage.
- [x] Report positive/negative label counts, missing-value and duplicate handling, leakage note, and data dictionary.

## Verification and delivery

- [x] Write README overview, ERD, audit findings, exact run commands, decisions, assumptions, known limits, and next steps.
- [x] Include migration files, synthetic data generator, query files, ML dataset preparation, and data dictionary.
- [ ] Record a video of at least 5 minutes: audit findings, ERD walkthrough, live EXPLAIN ANALYZE comparison, and leakage prevention.
- [ ] Optional bonus only after the core works: million-row query test, partial/covering index, order partitioning discussion, or FK-valid generator.
