package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;

import java.util.Optional;

public class GetTransactionUseCase {

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;

    public GetTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
    }

    public Optional<Transaction> get(String id) {
        TenantId tenantId = tenantContext.currentTenantId();
        return transactionRepository.findById(tenantId, TransactionId.parse(id));
    }
}
