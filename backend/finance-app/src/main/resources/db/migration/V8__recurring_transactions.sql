-- Recurring income/expense rules and occurrence ledger

CREATE TABLE recurring_transactions (
    id UUID PRIMARY KEY,
    tenant_id UUID NOT NULL REFERENCES tenants (id),
    type VARCHAR(20) NOT NULL,
    name VARCHAR(200) NOT NULL,
    amount NUMERIC(19, 4) NOT NULL CHECK (amount > 0),
    currency VARCHAR(3) NOT NULL,
    frequency VARCHAR(20) NOT NULL,
    anchor_date DATE NOT NULL,
    next_due_date DATE NOT NULL,
    category_id UUID REFERENCES categories (id),
    is_active BOOLEAN NOT NULL DEFAULT true,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT recurring_transactions_type_check CHECK (type IN ('INCOME', 'EXPENSE')),
    CONSTRAINT recurring_transactions_frequency_check CHECK (frequency IN ('WEEKLY', 'MONTHLY', 'YEARLY'))
);

CREATE INDEX idx_recurring_tenant_active ON recurring_transactions (tenant_id)
    WHERE deleted_at IS NULL;

CREATE INDEX idx_recurring_due_active ON recurring_transactions (next_due_date)
    WHERE deleted_at IS NULL AND is_active = true;

CREATE TABLE recurring_occurrences (
    id UUID PRIMARY KEY,
    tenant_id UUID NOT NULL REFERENCES tenants (id),
    recurring_id UUID NOT NULL REFERENCES recurring_transactions (id),
    scheduled_date DATE NOT NULL,
    transaction_id UUID REFERENCES transactions (id) ON DELETE SET NULL,
    status VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT recurring_occurrences_status_check CHECK (status IN ('CREATED', 'DUPLICATE', 'SKIPPED')),
    UNIQUE (recurring_id, scheduled_date)
);

CREATE INDEX idx_recurring_occurrences_tenant ON recurring_occurrences (tenant_id, recurring_id);

ALTER TABLE recurring_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE recurring_occurrences ENABLE ROW LEVEL SECURITY;

CREATE POLICY tenant_isolation_recurring_transactions ON recurring_transactions
    USING (
        tenant_id = NULLIF(current_setting('app.current_tenant_id', true), '')::uuid
    );

CREATE POLICY tenant_isolation_recurring_occurrences ON recurring_occurrences
    USING (
        tenant_id = NULLIF(current_setting('app.current_tenant_id', true), '')::uuid
    );
