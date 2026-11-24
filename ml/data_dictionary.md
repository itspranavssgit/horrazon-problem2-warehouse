# ML feature dictionary

| Column | Type | Meaning / missing handling |
|---|---|---|
| lead_pk | integer | Warehouse primary key for the retained lead. |
| lead_id | text | Source-system lead identifier; may be missing in source and duplicated. |
| source_legacy_id | integer | Legacy row identifier, unique in the migrated stage. |
| created_at | timestamp | Lead event time; determines the temporal split. |
| platform, campaign | category | Lead-time acquisition dimensions; unknown/unattributed values become `Unknown`. |
| lead_hour, lead_weekday | integer | India-local event hour and ISO weekday from the stored timestamp. |
| phone_valid, email_valid | boolean | Format checks only; no external identity verification. Null contact evaluates false in SQL. |
| earlier_orders | integer | Qualifying orders strictly before lead time; zero if none. |
| days_since_last_order | integer/null | Whole days since prior qualifying order; null means no earlier order. Keep null or impute with a sentinel plus missing flag downstream. |
| label_ordered_14d | boolean | At least one non-cancelled/non-returned order from lead time through (exclusive) 14 days. |
| split | category | `train` strictly before cutoff, otherwise `test`. |

Leakage prevention: features use only campaign/customer/contact and orders strictly before `created_at`; the label uses the subsequent 14-day window. The order table is queried with strict `< created_at` for all historical features. Duplicate phone leads are handled by retaining the earliest lead per phone. Leads without a complete 14-day observation window are excluded using the required `--observed-through` timestamp.

## Generated dataset summary

Using seed 42, cutoff `2026-07-01T00:00:00+05:30`, and observed-through `2026-11-11T23:59:59+05:30`, the checked-in file contains 12,290 deduplicated, fully observed leads: 11,343 train and 947 test; 3,818 positive labels and 8,472 negative labels. `days_since_last_order` is null where the customer had no earlier qualifying order; contact-format flags are false for missing values; unknown campaign/platform categories use `Unknown`.
