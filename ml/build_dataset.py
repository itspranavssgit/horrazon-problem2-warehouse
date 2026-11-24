"""Export a leakage-safe one-row-per-lead feature dataset with psql."""
import argparse
import os
import re
import subprocess
from datetime import datetime
from pathlib import Path

SQL_TEMPLATE = r"""WITH deduped_leads AS (
 SELECT l.*,row_number() OVER(PARTITION BY cu.phone ORDER BY l.created_at,l.lead_pk) phone_rank
 FROM lead l JOIN customer cu USING(customer_id)
), features AS (
 SELECT l.lead_pk,l.lead_id,l.source_legacy_id,l.created_at,
        coalesce(p.name,'Unknown') platform,coalesce(c.name,'Unknown') campaign,
        extract(hour from l.created_at AT TIME ZONE 'Asia/Kolkata')::int lead_hour,extract(isodow from l.created_at AT TIME ZONE 'Asia/Kolkata')::int lead_weekday,
        coalesce(cu.phone ~ '^\+?91[6-9][0-9]{9}$',false) phone_valid,
        coalesce(cu.email ~* '^[^@ ]+@[^@ ]+\.[^@ ]+$',false) email_valid,
        (SELECT count(*) FROM orders old WHERE old.customer_id=l.customer_id AND old.ordered_at<l.created_at AND old.status NOT IN ('cancelled','returned')) earlier_orders,
        (SELECT floor(extract(epoch FROM (l.created_at-max(old.ordered_at)))/86400)::int FROM orders old WHERE old.customer_id=l.customer_id AND old.ordered_at<l.created_at AND old.status NOT IN ('cancelled','returned')) days_since_last_order,
        EXISTS(SELECT 1 FROM orders o WHERE o.customer_id=l.customer_id AND o.ordered_at>=l.created_at AND o.ordered_at<l.created_at+interval '14 days' AND o.status NOT IN ('cancelled','returned')) label_ordered_14d
 FROM deduped_leads l JOIN customer cu USING(customer_id) LEFT JOIN campaign c USING(campaign_id) LEFT JOIN platform p USING(platform_id)
 WHERE l.phone_rank=1 AND l.created_at+interval '14 days'<=TIMESTAMPTZ '__OBSERVED__'
), cutoff AS (SELECT TIMESTAMPTZ '__CUTOFF__' cut)
SELECT f.*,CASE WHEN f.created_at<(SELECT cut FROM cutoff) THEN 'train' ELSE 'test' END split FROM features f ORDER BY created_at,lead_pk"""

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--database-url', default=os.getenv('DATABASE_URL'))
    parser.add_argument('--cutoff', required=True, help='ISO timestamp; earlier leads train, cutoff and later leads test')
    parser.add_argument('--observed-through', required=True, help='last timestamp for which complete order outcomes are available')
    parser.add_argument('--output', default='ml/lead_features.csv')
    args = parser.parse_args()
    if not args.database_url:
        parser.error('set DATABASE_URL or --database-url')
    try:
        datetime.fromisoformat(args.cutoff.replace('Z', '+00:00'))
    except ValueError:
        parser.error('--cutoff must be an ISO date or timestamp')
    if not re.fullmatch(r'[0-9TZ:+.\- ]+', args.cutoff):
        parser.error('--cutoff contains unsupported characters')
    try:
        datetime.fromisoformat(args.observed_through.replace('Z', '+00:00'))
    except ValueError:
        parser.error('--observed-through must be an ISO date or timestamp')
    if not re.fullmatch(r'[0-9TZ:+.\- ]+', args.observed_through):
        parser.error('--observed-through contains unsupported characters')
    query = SQL_TEMPLATE.replace('__CUTOFF__', args.cutoff).replace('__OBSERVED__', args.observed_through)
    output = Path(args.output).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    copy_command = f"\\copy ({query}) TO '{str(output).replace("'", "''")}' WITH (FORMAT CSV, HEADER true)"
    subprocess.run(['psql', args.database_url, '-X', '-v', 'ON_ERROR_STOP=1', '-c', copy_command], check=True)
    # Count labels from the generated CSV without loading external dependencies.
    import csv
    with output.open(newline='', encoding='utf-8') as f:
        rows = csv.DictReader(f)
        total = yes = 0
        for row in rows:
            total += 1
            yes += row['label_ordered_14d'] == 't'
    print(f'{total} rows; yes={yes}; no={total-yes}; output={output}')

if __name__ == '__main__':
    main()
