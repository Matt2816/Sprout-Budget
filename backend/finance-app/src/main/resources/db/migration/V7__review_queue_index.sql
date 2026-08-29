CREATE INDEX idx_transactions_tenant_needs_review
    ON transactions (tenant_id, transaction_date DESC, id DESC)
    WHERE category_id IS NULL;
