"""Integration checks for a loaded disposable PostgreSQL database."""
import csv
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DB = os.getenv('DATABASE_URL')

@unittest.skipUnless(DB, 'set DATABASE_URL to a disposable migrated PostgreSQL database')
class WarehouseIntegrationTests(unittest.TestCase):
    def psql(self, sql):
        return subprocess.check_output(['psql', DB, '-X', '-v', 'ON_ERROR_STOP=1', '-At', '-c', sql], cwd=ROOT, text=True).strip()

    def test_stage_and_model_counts(self):
        stage, daily, orders, items, rejected = map(int, self.psql("SELECT (SELECT count(*) FROM legacy_stage),(SELECT count(*) FROM daily_ad_spend),(SELECT count(*) FROM orders),(SELECT count(*) FROM order_item),(SELECT count(*) FROM migration_reject)").split('|'))
        self.assertEqual(stage, 50000)
        self.assertGreater(daily, 0)
        self.assertGreater(orders, 0)
        self.assertEqual(items, orders)
        self.assertGreater(rejected, 0)

    def test_duplicate_phone_leads_are_preserved(self):
        count = int(self.psql("SELECT count(*) FROM (SELECT cu.phone FROM lead l JOIN customer cu USING(customer_id) GROUP BY cu.phone HAVING count(DISTINCT l.lead_id)>1) d"))
        self.assertGreater(count, 0)

    def test_constraints_and_queries(self):
        self.assertEqual(self.psql("SELECT count(*) FROM lead l LEFT JOIN customer c USING(customer_id) WHERE c.customer_id IS NULL"), '0')
        subprocess.run(['psql', DB, '-X', '-v', 'ON_ERROR_STOP=1', '-f', 'sql/queries/queries.sql'], cwd=ROOT, stdout=subprocess.DEVNULL, check=True)

    def test_ml_export_is_unique_by_phone_and_has_both_classes(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            output = Path(temp_dir) / 'features.csv'
            subprocess.run(['python3', 'ml/build_dataset.py', '--cutoff', '2026-07-01T00:00:00+05:30', '--observed-through', '2026-11-11T23:59:59+05:30', '--output', str(output)], cwd=ROOT, env={**os.environ, 'DATABASE_URL': DB}, check=True, stdout=subprocess.DEVNULL)
            with output.open(newline='', encoding='utf-8') as f:
                rows = list(csv.DictReader(f))
            self.assertTrue(rows)
            self.assertEqual(len(rows), len({r['lead_pk'] for r in rows}))
            self.assertEqual({r['split'] for r in rows}, {'train', 'test'})
            self.assertEqual({r['label_ordered_14d'] for r in rows}, {'t', 'f'})

if __name__ == '__main__':
    unittest.main()
