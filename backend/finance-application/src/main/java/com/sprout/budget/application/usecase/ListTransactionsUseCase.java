package com.sprout.budget.application.usecase;

import com.sprout.budget.application.insights.TransactionListPeriod;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.TransactionPageResult;
import com.sprout.budget.application.result.TransactionReviewPageResult;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.Transaction;

import java.time.LocalDate;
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
        return list(cursor, limit, null);
    }

    public TransactionPageResult list(String cursor, int limit, TransactionListPeriod period) {
        TenantId tenantId = tenantContext.currentTenantId();
        int pageSize = Math.min(Math.max(limit, 1), 100);

        TransactionPageResult.Cursor decoded = TransactionPageResult.decodeCursor(cursor);
        LocalDate cursorDate = decoded == null ? null : decoded.date();
        var cursorId = decoded == null ? null : decoded.id();

        List<Transaction> transactions = period == null
                ? transactionRepository.findPage(tenantId, cursorDate, cursorId, pageSize + 1)
                : transactionRepository.findPageInPeriod(
                        tenantId,
                        period.startInclusive(),
                        period.endExclusive(),
                        cursorDate,
                        cursorId,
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
        return listNeedsReview(cursor, limit, null);
    }

    public TransactionReviewPageResult listNeedsReview(String cursor, int limit, TransactionListPeriod period) {
        TenantId tenantId = tenantContext.currentTenantId();
        int pageSize = Math.min(Math.max(limit, 1), 100);

        LocalDate startInclusive = period == null ? null : period.startInclusive();
        LocalDate endExclusive = period == null ? null : period.endExclusive();

        TransactionPageResult.Cursor decoded = TransactionPageResult.decodeCursor(cursor);
        List<Transaction> transactions = transactionRepository.findNeedsReviewPage(
                tenantId,
                startInclusive,
                endExclusive,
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

        long totalCount = period == null
                ? transactionRepository.countNeedsReview(tenantId)
                : transactionRepository.countNeedsReview(tenantId, startInclusive, endExclusive);
        return new TransactionReviewPageResult(transactions, nextCursor, totalCount);
    }
}
