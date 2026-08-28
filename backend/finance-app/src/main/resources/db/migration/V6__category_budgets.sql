-- Sprout Budget V6 — per-category monthly budgets

ALTER TABLE categories ADD COLUMN IF NOT EXISTS monthly_budget NUMERIC(19, 4);

-- Seed sample budgets for the default tenant (UI testing)
UPDATE categories SET monthly_budget = 200.00
WHERE tenant_id = '00000000-0000-0000-0000-000000000001' AND slug = 'coffee';

UPDATE categories SET monthly_budget = 350.00
WHERE tenant_id = '00000000-0000-0000-0000-000000000001' AND slug = 'dining';

UPDATE categories SET monthly_budget = 150.00
WHERE tenant_id = '00000000-0000-0000-0000-000000000001' AND slug = 'entertainment';

UPDATE categories SET monthly_budget = 120.00
WHERE tenant_id = '00000000-0000-0000-0000-000000000001' AND slug = 'gas';

UPDATE categories SET monthly_budget = 500.00
WHERE tenant_id = '00000000-0000-0000-0000-000000000001' AND slug = 'groceries';

UPDATE categories SET monthly_budget = 75.00
WHERE tenant_id = '00000000-0000-0000-0000-000000000001' AND slug = 'subscriptions';
