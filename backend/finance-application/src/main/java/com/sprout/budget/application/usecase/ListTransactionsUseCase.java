package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.TransactionPageResult;
import com.sprout.budget.application.result.TransactionReviewPageResult;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.Transaction;

import java.util.List;

public class ListTransactionsUseCase {

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;

    public ListTransactionsUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
    }

    public TransactionPageResult list(String cursor, int limit) {
        TenantId tenantId = tenantContext.currentTenantId();
        int pageSize = Math.min(Math.max(limit, 1), 100);

        TransactionPageResult.Cursor decoded = TransactionPageResult.decodeCursor(cursor);
        List<Transaction> transactions = transactionRepository.findPage(
                tenantId,
                decoded == null ? null : decoded.date(),
                decoded == null ? null : decoded.id(),
                pageSize + 1
        );

        String nextCursor = null;
        if (transactions.size() > pageSize) {
            Transaction last = transactions.get(pageSize - 1);
            nextCursor = TransactionPageResult.encodeCursor(
                    last.transactionDate(),
                    last.id()
            );
            transactions = transactions.subList(0, pageSize);
        }

        return new TransactionPageResult(transactions, nextCursor);
    }

    public TransactionReviewPageResult listNeedsReview(String cursor, int limit) {
        TenantId tenantId = tenantContext.currentTenantId();
        int pageSize = Math.min(Math.max(limit, 1), 100);

        TransactionPageResult.Cursor decoded = TransactionPageResult.decodeCursor(cursor);
        List<Transaction> transactions = transactionRepository.findNeedsReviewPage(
                tenantId,
                decoded == null ? null : decoded.date(),
                decoded == null ? null : decoded.id(),
                pageSize + 1
        );

        String nextCursor = null;
        if (transactions.size() > pageSize) {
            Transaction last = transactions.get(pageSize - 1);
            nextCursor = TransactionPageResult.encodeCursor(
                    last.transactionDate(),
                    last.id()
            );
            transactions = transactions.subList(0, pageSize);
        }

        long totalCount = transactionRepository.countNeedsReview(tenantId);
        return new TransactionReviewPageResult(transactions, nextCursor, totalCount);
    }
}
