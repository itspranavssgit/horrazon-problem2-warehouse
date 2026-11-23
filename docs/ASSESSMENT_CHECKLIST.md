# Problem 2 assessment checklist

Track each item as not started, in progress, or complete. Do not mark work complete until it exists and has been independently checked.

## Audit and redesign

- [ ] Generate approximately 50,000 synthetic legacy rows with valid fictional data only.
- [ ] Identify at least six data/design defects; for each, write a proving SQL query and one sentence on business impact.
- [ ] Model campaigns, daily ad spend, customers, leads, products, hierarchical categories, orders, and order items in 3NF.
- [ ] Include primary/foreign keys and at least four constraint kinds: NOT NULL, UNIQUE, CHECK, and FOREIGN KEY.
- [ ] Use NUMERIC for money, proper date/time types, and store GST rate on each order item.
- [ ] Explain one design choice each for 1NF, 2NF, and 3NF; create an ERD.

## Migration and eight SQL queries

- [ ] Migrate legacy data into the new model; route non-migratable rows to a reject table.
- [ ] Compare row counts, total spend, and order value before/after; explain differences, including repeated spend.
- [ ] Add a short comment to each required query explaining its purpose and approach.
- [ ] Query 1: weekly campaign CTR and CPC, safely handling zero clicks.
- [ ] Query 2: rank net revenue by campaign within platform using a window function.
- [ ] Query 3: campaign funnel (leads, customers ordering within 14 days, conversion percentage).
- [ ] Query 4: attribute each order to the customer's latest lead before the order; show unattributed orders.
- [ ] Query 5: platform daily spend with running total and seven-day moving average, including no-spend days.
- [ ] Query 6: duplicate leads by phone and different lead ID; retain earliest.
- [ ] Query 7: net revenue rolled through category hierarchy using recursive CTE.
- [ ] Query 8: monthly CAC and ROAS by campaign; new customer means first-ever order in that month.

## Performance and ML-ready data

- [ ] Identify two slowest queries; capture EXPLAIN ANALYZE before and after one relevant index per query.
- [ ] Explain plan changes in plain language and give one example of an index that would not help, with reason.
- [ ] Build one ML row per lead to predict an order within 14 days; include at least six features known at lead time.
- [ ] Use a date-based train/test cutoff and prevent future information leakage.
- [ ] Report positive/negative label counts, missing-value and duplicate handling, leakage note, and data dictionary.

## Verification and delivery

- [ ] Write README overview, ERD, audit findings, exact run commands, decisions, assumptions, known limits, and next steps.
- [ ] Include migration files, synthetic data generator, query files, ML dataset preparation, and data dictionary.
- [ ] Record a video of at least 5 minutes: audit findings, ERD walkthrough, live EXPLAIN ANALYZE comparison, and leakage prevention.
- [ ] Optional bonus only after the core works: million-row query test, partial/covering index, order partitioning discussion, or FK-valid generator.
