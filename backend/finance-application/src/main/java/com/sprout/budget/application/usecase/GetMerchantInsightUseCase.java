package com.sprout.budget.application.usecase;

import com.sprout.budget.application.insights.InsightsChartMonths;
import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.insights.TransactionSpendMath;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.MerchantInsightResult;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

public class GetMerchantInsightUseCase {

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;
    private final ClockPort clockPort;

    public GetMerchantInsightUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            ClockPort clockPort
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
        this.clockPort = clockPort;
    }

    public Optional<MerchantInsightResult> execute(
            String normalizedMerchant,
            InsightsPreset preset,
            LocalDate from,
            LocalDate toInclusive,
            String cursor,
            int limit
    ) {
        if (normalizedMerchant == null || normalizedMerchant.isBlank()) {
            return Optional.empty();
        }

        TenantId tenantId = tenantContext.currentTenantId();
        InsightsPeriod period = InsightsPeriod.resolve(preset, from, toInclusive, clockPort.today());

        long transactionCount = transactionRepository.countByMerchant(
                tenantId,
                normalizedMerchant,
                period.from(),
                period.toExclusive()
        );

        BigDecimal totalSpent = transactionRepository.sumByMonthForMerchant(
                tenantId,
                normalizedMerchant,
                period.from(),
                period.toExclusive()
        ).stream()
                .map(MonthlyTotalAggregate::total)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        totalSpent = TransactionSpendMath.netExpenseMagnitude(totalSpent);

        List<YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(
                period,
                InsightsChartMonths.chartMaxMonths(period)
        );

        List<MonthlyTotalAggregate> monthlyRows = transactionRepository.sumByMonthForMerchant(
                tenantId,
                normalizedMerchant,
                months.getFirst().atDay(1),
                period.toExclusive()
        );
        Map<YearMonth, BigDecimal> monthlyMap = monthlyRows.stream()
                .collect(Collectors.toMap(
                        row -> YearMonth.of(row.year(), row.month()),
                        row -> TransactionSpendMath.netExpenseMagnitude(row.total())
                ));

        List<MerchantInsightResult.MonthlyTotal> monthlyTotals = months.stream()
                .map(ym -> new MerchantInsightResult.MonthlyTotal(
                        ym.toString(),
                        monthlyMap.getOrDefault(ym, BigDecimal.ZERO)
                ))
                .toList();

        int pageSize = Math.min(Math.max(limit, 1), 100);

        LocalDate cursorDate = null;
        var cursorId = (com.sprout.budget.domain.transaction.TransactionId) null;
        if (cursor != null && !cursor.isBlank()) {
            String[] parts = cursor.split("\\|");
            if (parts.length != 2) {
                throw new IllegalArgumentException("Invalid cursor");
            }
            try {
                cursorDate = LocalDate.parse(parts[0]);
                cursorId = com.sprout.budget.domain.transaction.TransactionId.parse(parts[1]);
            } catch (RuntimeException ex) {
                throw new IllegalArgumentException("Invalid cursor");
            }
        }

        List<Transaction> transactions = transactionRepository.findPageFilteredByMerchant(
                tenantId,
                period.from(),
                period.toExclusive(),
                normalizedMerchant,
                cursorDate,
                cursorId,
                pageSize + 1
        );

        String nextCursor = "";
        if (transactions.size() > pageSize) {
            Transaction last = transactions.get(pageSize - 1);
            nextCursor = last.transactionDate() + "|" + last.id().value();
            transactions = transactions.subList(0, pageSize);
        }

        return Optional.of(new MerchantInsightResult(
                normalizedMerchant,
                period,
                totalSpent,
                transactionCount,
                monthlyTotals,
                transactions,
                nextCursor
        ));
    }
}
