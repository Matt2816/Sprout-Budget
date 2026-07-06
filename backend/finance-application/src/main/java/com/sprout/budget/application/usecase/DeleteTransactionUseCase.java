package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.transaction.TransactionId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

public class DeleteTransactionUseCase {

    private static final Logger log = LoggerFactory.getLogger(DeleteTransactionUseCase.class);

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;

    public DeleteTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
    }

    public boolean delete(String transactionId) {
        boolean deleted = transactionRepository.delete(
                tenantContext.currentTenantId(),
                TransactionId.parse(transactionId)
        );
        if (deleted) {
            log.info("Transaction deleted tenant={} transactionId={}", tenantContext.currentTenantId(), transactionId);
        }
        return deleted;
    }
}
