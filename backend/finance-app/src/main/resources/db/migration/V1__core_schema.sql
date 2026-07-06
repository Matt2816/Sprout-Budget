-- Sprout Budget Phase 1 — core schema (transactions, categories, merchant rules)

CREATE TABLE tenants (
    id              UUID PRIMARY KEY,
    name            VARCHAR(255) NOT NULL,
    deployment_mode VARCHAR(20)  NOT NULL DEFAULT 'SELFHOST',
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now()
);

INSERT INTO tenants (id, name, deployment_mode)
VALUES ('00000000-0000-0000-0000-000000000001', 'Default Household', 'SELFHOST');

CREATE TABLE categories (
    id          UUID PRIMARY KEY,
    tenant_id   UUID         NOT NULL REFERENCES tenants (id),
    name        VARCHAR(100) NOT NULL,
    icon        VARCHAR(50),
    color       VARCHAR(20),
    sort_order  INT          NOT NULL DEFAULT 0,
    is_system   BOOLEAN      NOT NULL DEFAULT false,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, name)
);

INSERT INTO categories (id, tenant_id, name, icon, color, sort_order, is_system) VALUES
    ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', 'Groceries',       'shopping_cart', '#4CAF50', 10, true),
    ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001', 'Dining',          'restaurant',    '#FF9800', 20, true),
    ('10000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-000000000001', 'Transportation',  'directions_car','#2196F3', 30, true),
    ('10000000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-000000000001', 'Shopping',        'shopping_bag',  '#9C27B0', 40, true),
    ('10000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-000000000001', 'Entertainment',   'movie',         '#E91E63', 50, true),
    ('10000000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-000000000001', 'Bills & Utilities','receipt',      '#607D8B', 60, true),
    ('10000000-0000-0000-0000-000000000007', '00000000-0000-0000-0000-000000000001', 'Health',          'local_hospital','#F44336', 70, true),
    ('10000000-0000-0000-0000-000000000008', '00000000-0000-0000-0000-000000000001', 'Income',          'payments',      '#00897B', 80, true),
    ('10000000-0000-0000-0000-000000000009', '00000000-0000-0000-0000-000000000001', 'Other',           'more_horiz',    '#9E9E9E', 999, true);

CREATE TABLE transactions (
    id                       UUID PRIMARY KEY,
    tenant_id                UUID           NOT NULL REFERENCES tenants (id),
    account_id               UUID,
    amount                   NUMERIC(19, 4) NOT NULL,
    currency                 CHAR(3)        NOT NULL DEFAULT 'USD',
    description              VARCHAR(500),
    raw_merchant             VARCHAR(500)   NOT NULL,
    normalized_merchant      VARCHAR(500)   NOT NULL,
    transaction_date         DATE           NOT NULL,
    source                   VARCHAR(20)    NOT NULL,
    confidence_level         VARCHAR(20)    NOT NULL DEFAULT 'HIGH',
    dedupe_fingerprint       VARCHAR(64)    NOT NULL,
    wallet_legacy_fingerprint VARCHAR(64),
    category_id              UUID           REFERENCES categories (id),
    external_id              VARCHAR(255),
    location                 TEXT,
    card_type                VARCHAR(50),
    created_at               TIMESTAMPTZ    NOT NULL DEFAULT now(),
    updated_at               TIMESTAMPTZ    NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, dedupe_fingerprint)
);

CREATE INDEX idx_transactions_tenant_date
    ON transactions (tenant_id, transaction_date DESC, id DESC);

CREATE INDEX idx_transactions_tenant_merchant
    ON transactions (tenant_id, normalized_merchant);

CREATE INDEX idx_transactions_wallet_legacy
    ON transactions (tenant_id, wallet_legacy_fingerprint)
    WHERE wallet_legacy_fingerprint IS NOT NULL;

CREATE TABLE merchant_rules (
    id                  UUID PRIMARY KEY,
    tenant_id           UUID REFERENCES tenants (id),
    pattern             VARCHAR(500) NOT NULL,
    normalized_pattern  VARCHAR(500) NOT NULL,
    match_type          VARCHAR(20)  NOT NULL,
    category_id         UUID         NOT NULL REFERENCES categories (id),
    priority            INT          NOT NULL DEFAULT 100,
    enabled             BOOLEAN      NOT NULL DEFAULT true,
    created_at          TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX idx_merchant_rules_tenant
    ON merchant_rules (tenant_id, enabled, priority);

-- Seed global merchant rules (tenant_id NULL = applies to all tenants)
INSERT INTO merchant_rules (id, tenant_id, pattern, normalized_pattern, match_type, category_id, priority) VALUES
    ('20000000-0000-0000-0000-000000000001', NULL, 'wendys',       'wendys',       'CONTAINS',    '10000000-0000-0000-0000-000000000002', 10),
    ('20000000-0000-0000-0000-000000000002', NULL, 'starbucks',    'starbucks',    'CONTAINS',    '10000000-0000-0000-0000-000000000002', 10),
    ('20000000-0000-0000-0000-000000000003', NULL, 'walmart',      'walmart',      'CONTAINS',    '10000000-0000-0000-0000-000000000001', 10),
    ('20000000-0000-0000-0000-000000000004', NULL, 'costco',       'costco',       'CONTAINS',    '10000000-0000-0000-0000-000000000001', 10),
    ('20000000-0000-0000-0000-000000000005', NULL, 'uber',         'uber',         'STARTS_WITH', '10000000-0000-0000-0000-000000000003', 10),
    ('20000000-0000-0000-0000-000000000006', NULL, 'amazon',       'amazon',       'CONTAINS',    '10000000-0000-0000-0000-000000000004', 10),
    ('20000000-0000-0000-0000-000000000007', NULL, 'netflix',      'netflix',      'CONTAINS',    '10000000-0000-0000-0000-000000000005', 10),
    ('20000000-0000-0000-0000-000000000008', NULL, 'spotify',      'spotify',      'CONTAINS',    '10000000-0000-0000-0000-000000000005', 10);

CREATE TABLE idempotency_keys (
    key           VARCHAR(64)  NOT NULL,
    tenant_id     UUID         NOT NULL REFERENCES tenants (id),
    endpoint      VARCHAR(100) NOT NULL,
    response_body TEXT         NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now(),
    expires_at    TIMESTAMPTZ  NOT NULL,
    PRIMARY KEY (key, tenant_id)
);

CREATE INDEX idx_idempotency_expires ON idempotency_keys (expires_at);
