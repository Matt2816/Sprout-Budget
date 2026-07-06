-- Sprout Budget V2 — FM merchant intelligence seeds, category slugs, Phase 2 catalog schema

ALTER TABLE categories ADD COLUMN IF NOT EXISTS slug VARCHAR(100);

UPDATE categories SET slug = 'groceries' WHERE id = '10000000-0000-0000-0000-000000000001';
UPDATE categories SET slug = 'dining' WHERE id = '10000000-0000-0000-0000-000000000002';
UPDATE categories SET slug = 'transit', name = 'Transit' WHERE id = '10000000-0000-0000-0000-000000000003';
UPDATE categories SET slug = 'shopping' WHERE id = '10000000-0000-0000-0000-000000000004';
UPDATE categories SET slug = 'entertainment' WHERE id = '10000000-0000-0000-0000-000000000005';
UPDATE categories SET slug = 'utilities', name = 'Utilities' WHERE id = '10000000-0000-0000-0000-000000000006';
UPDATE categories SET slug = 'health' WHERE id = '10000000-0000-0000-0000-000000000007';
UPDATE categories SET slug = 'income' WHERE id = '10000000-0000-0000-0000-000000000008';
UPDATE categories SET slug = 'uncategorized', name = 'Uncategorized' WHERE id = '10000000-0000-0000-0000-000000000009';

INSERT INTO categories (id, tenant_id, slug, name, icon, color, sort_order, is_system) VALUES
    ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000001', 'coffee',        'Coffee',        'coffee',        '#795548', 15, true),
    ('10000000-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-000000000001', 'travel',        'Travel',        'flight',        '#3F51B5', 75, true),
    ('10000000-0000-0000-0000-00000000000c', '00000000-0000-0000-0000-000000000001', 'alcohol',       'Alcohol',       'local_bar',     '#8D6E63', 85, true),
    ('10000000-0000-0000-0000-00000000000d', '00000000-0000-0000-0000-000000000001', 'subscriptions', 'Subscriptions', 'subscriptions', '#673AB7', 95, true),
    ('10000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-000000000001', 'gas',           'Gas',           'local_gas_station','#FF5722', 35, true)
ON CONFLICT (id) DO NOTHING;

ALTER TABLE categories ALTER COLUMN slug SET NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS idx_categories_tenant_slug ON categories (tenant_id, slug);

ALTER TABLE merchant_rules ALTER COLUMN pattern TYPE TEXT;
ALTER TABLE merchant_rules ALTER COLUMN normalized_pattern TYPE TEXT;

DELETE FROM merchant_rules WHERE tenant_id IS NULL;

INSERT INTO merchant_rules (id, tenant_id, pattern, normalized_pattern, match_type, category_id, priority) VALUES
    ('20000000-0000-0000-0000-000000000001', NULL, '(?i)starbucks|tim hortons|second cup|coffee|espresso|booster juice|kava coffee|pilot coffee|mos mos|black sheep coffee|greta yyz|edna|lite bite|midnight cookie|scooped|its tea|la diperie|sp butter baker|good gang ice cream|acai brazil|tropical joe''s|grandma loves you|bobbie sue''s', '(?i)starbucks|tim hortons|second cup|coffee|espresso|booster juice|kava coffee|pilot coffee|mos mos|black sheep coffee|greta yyz|edna|lite bite|midnight cookie|scooped|its tea|la diperie|sp butter baker|good gang ice cream|acai brazil|tropical joe''s|grandma loves you|bobbie sue''s', 'REGEX', '10000000-0000-0000-0000-00000000000a', 10),
    ('20000000-0000-0000-0000-000000000002', NULL, '(?i)costco|loblaws|sobeys|metro|walmart|no frills|freshco|grocery|whole foods', '(?i)costco|loblaws|sobeys|metro|walmart|no frills|freshco|grocery|whole foods', 'REGEX', '10000000-0000-0000-0000-000000000001', 20),
    ('20000000-0000-0000-0000-000000000003', NULL, '(?i)wendys|mcdonald|burger|pizza|restaurant|uber eats|doordash|skip the dishes|cherry st bbq|aanch|halibut house|hojo''s|oklahoma burgers|king fresh|bricks & barley|st louis|gb hand-pulled|richmond station|tst-cabano''s|dominos|chick-fil-a|jimmy the greek|quesada|fat bastard|m.t. bellies|swiss chalet|mcdonald''s|tst-nature''s|ls crock|muni robata|thorowest|chica''s|mandarin|eaton ruby thai|555 boat|ikkousha|mizzica|minami|poulet rouge|kost|shake shack|craft beer|maple leaf|el charro|tst-bff|tst-gusto|tst-old school|tst-fox|tst-gus|tst-tahini|tst-burgers|tst-cherry''s|tst-laissez|hi bowl|rfbt|mandarin scarborough|tst-terroni|union chicken|the wren|wanas shawarma|tst-gus tacos|tst-fox on john|tst-cherry''s high dive|tst-burgers n'' fries|tst-laissez faire', '(?i)wendys|mcdonald|burger|pizza|restaurant|uber eats|doordash|skip the dishes|cherry st bbq|aanch|halibut house|hojo''s|oklahoma burgers|king fresh|bricks & barley|st louis|gb hand-pulled|richmond station|tst-cabano''s|dominos|chick-fil-a|jimmy the greek|quesada|fat bastard|m.t. bellies|swiss chalet|mcdonald''s|tst-nature''s|ls crock|muni robata|thorowest|chica''s|mandarin|eaton ruby thai|555 boat|ikkousha|mizzica|minami|poulet rouge|kost|shake shack|craft beer|maple leaf|el charro|tst-bff|tst-gusto|tst-old school|tst-fox|tst-gus|tst-tahini|tst-burgers|tst-cherry''s|tst-laissez|hi bowl|rfbt|mandarin scarborough|tst-terroni|union chicken|the wren|wanas shawarma|tst-gus tacos|tst-fox on john|tst-cherry''s high dive|tst-burgers n'' fries|tst-laissez faire', 'REGEX', '10000000-0000-0000-0000-000000000002', 30),
    ('20000000-0000-0000-0000-000000000004', NULL, '(?i)ttc|presto|uber|lyft|bolt|bike share|metrolinx|go transit', '(?i)ttc|presto|uber|lyft|bolt|bike share|metrolinx|go transit', 'REGEX', '10000000-0000-0000-0000-000000000003', 40),
    ('20000000-0000-0000-0000-000000000005', NULL, '(?i)netflix|spotify|cinema|theatre|steam|cineplex', '(?i)netflix|spotify|cinema|theatre|steam|cineplex', 'REGEX', '10000000-0000-0000-0000-000000000005', 50),
    ('20000000-0000-0000-0000-000000000006', NULL, '(?i)amazon|best buy|indigo|winners|mall|rock auto|walmart.ca|canadiantire.ca|sportchek|aerosom|airwalxhk|name-cheap|dollarama|shoppers|homesense|michaels|ikea|marshalls|gap|old navy|north face|columbia|new balance|american eagle|marks|sephora|etsy|rw & co.|sp mejuri|limestone organic|macewen|onroute|01786 circle k|oldnavy.com|the home depot|dr. diaa|anthropic|whole foods|apple store', '(?i)amazon|best buy|indigo|winners|mall|rock auto|walmart.ca|canadiantire.ca|sportchek|aerosom|airwalxhk|name-cheap|dollarama|shoppers|homesense|michaels|ikea|marshalls|gap|old navy|north face|columbia|new balance|american eagle|marks|sephora|etsy|rw & co.|sp mejuri|limestone organic|macewen|onroute|01786 circle k|oldnavy.com|the home depot|dr. diaa|anthropic|whole foods|apple store', 'REGEX', '10000000-0000-0000-0000-000000000004', 60),
    ('20000000-0000-0000-0000-000000000007', NULL, '(?i)hydro|rogers|bell|telus|internet|utility', '(?i)hydro|rogers|bell|telus|internet|utility', 'REGEX', '10000000-0000-0000-0000-000000000006', 70),
    ('20000000-0000-0000-0000-000000000008', NULL, '(?i)pharmacy|shoppers|rexall|hospital|dental|clinic|dr. diaa', '(?i)pharmacy|shoppers|rexall|hospital|dental|clinic|dr. diaa', 'REGEX', '10000000-0000-0000-0000-000000000007', 80),
    ('20000000-0000-0000-0000-000000000009', NULL, '(?i)airbnb|air transat|via rail|hotwire|mount st louis|sodexo live|airalo', '(?i)airbnb|air transat|via rail|hotwire|mount st louis|sodexo live|airalo', 'REGEX', '10000000-0000-0000-0000-00000000000b', 90),
    ('20000000-0000-0000-0000-00000000000a', NULL, '(?i)lcbo|molson', '(?i)lcbo|molson', 'REGEX', '10000000-0000-0000-0000-00000000000c', 100),
    ('20000000-0000-0000-0000-00000000000b', NULL, '(?i)amazon prime|apple.com/bill|spotify|freedom mobile|microsoft|anthropic|netflix|membership fee|uber one', '(?i)amazon prime|apple.com/bill|spotify|freedom mobile|microsoft|anthropic|netflix|membership fee|uber one', 'REGEX', '10000000-0000-0000-0000-00000000000d', 110),
    ('20000000-0000-0000-0000-00000000000c', NULL, '(?i)petro-canada|esso|circle k|canadian tire gas|pioneer|gales gas|shell|husky|co-op|ultramar|mohawk|chevron|kum & go|7-eleven', '(?i)petro-canada|esso|circle k|canadian tire gas|pioneer|gales gas|shell|husky|co-op|ultramar|mohawk|chevron|kum & go|7-eleven', 'REGEX', '10000000-0000-0000-0000-00000000000e', 120),
    ('20000000-0000-0000-0000-00000000000d', NULL, '(?i)copernicus lodge', '(?i)copernicus lodge', 'REGEX', '10000000-0000-0000-0000-000000000009', 130);

-- Phase 2: merchant catalog + fuzzy resolution (pg_trgm)
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE merchants (
    id              UUID PRIMARY KEY,
    tenant_id       UUID REFERENCES tenants (id),
    canonical_name  VARCHAR(255) NOT NULL,
    category_slug   VARCHAR(100),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE merchant_aliases (
    id              UUID PRIMARY KEY,
    merchant_id     UUID NOT NULL REFERENCES merchants (id) ON DELETE CASCADE,
    normalized_name VARCHAR(500) NOT NULL,
    source          VARCHAR(50) NOT NULL DEFAULT 'seed',
    confidence      NUMERIC(5, 4),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (normalized_name)
);

CREATE INDEX idx_merchant_aliases_trgm
    ON merchant_aliases USING gin (normalized_name gin_trgm_ops);

CREATE INDEX idx_merchants_tenant
    ON merchants (tenant_id);
