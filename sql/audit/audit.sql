-- Run after loading CSV into legacy_stage. Each query demonstrates a distinct failure mode.
-- 1: malformed date strings (business impact: reports silently omit or misbucket dates).
SELECT count(*) AS bad_dates FROM legacy_stage WHERE safe_date(record_date) IS NULL;
SELECT count(*) AS bad_impressions FROM legacy_stage WHERE impressions !~ '^\d+$';
-- 3: clicks exceed impressions (impact: impossible CTR).
SELECT count(*) AS impossible_clicks FROM legacy_stage WHERE clicks ~ '^\d+$' AND impressions ~ '^\d+$' AND clicks::bigint>impressions::bigint;
-- 4: missing identifiers (impact: cannot deduplicate or join customer journey).
SELECT count(*) AS missing_lead_keys FROM legacy_stage WHERE nullif(trim(lead_id),'') IS NULL;
-- 5: multiple spellings for same platform (impact: fragmented platform reporting).
SELECT lower(trim(platform)),count(DISTINCT platform) FROM legacy_stage GROUP BY 1;
-- 6: repeated spend on each row rather than once per campaign-day (impact: inflated spend totals).
SELECT CASE WHEN lower(trim(platform)) LIKE '%meta%' OR lower(trim(platform))='instagram' THEN 'Meta' ELSE 'Google' END canonical_platform,campaign_name,record_date,count(*) rows,sum(ad_spend::numeric) repeated_spend,max(ad_spend::numeric) likely_daily_spend FROM legacy_stage GROUP BY 1,2,3 HAVING count(*)>1 ORDER BY rows DESC LIMIT 20;
-- 7: invalid email and packed hierarchy (impact: unusable contact and category analytics).
SELECT count(*) FILTER(WHERE lead_email !~* '^[^@ ]+@[^@ ]+\.[^@ ]+$') invalid_email, count(*) FILTER(WHERE category_path !~ ' > ') malformed_category FROM legacy_stage;
