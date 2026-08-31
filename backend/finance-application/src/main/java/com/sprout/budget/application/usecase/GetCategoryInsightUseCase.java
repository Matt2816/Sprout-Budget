package com.sprout.budget.application.usecase;

import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.CategoryInsightResult;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

public class GetCategoryInsightUseCase {

    private static final String INCOME_SLUG = "income";

    private final TenantContextPort tenantContext;
    private final CategoryRepository categoryRepository;
    private final TransactionRepository transactionRepository;
    private final GetInsightsUseCase getInsightsUseCase;
    private final ClockPort clockPort;

    public GetCategoryInsightUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository,
            GetInsightsUseCase getInsightsUseCase,
            ClockPort clockPort
    ) {
        this.tenantContext = tenantContext;
        this.categoryRepository = categoryRepository;
        this.transactionRepository = transactionRepository;
        this.getInsightsUseCase = getInsightsUseCase;
        this.clockPort = clockPort;
    }

    public Optional<CategoryInsightResult> execute(
            String categoryIdRaw,
            InsightsPreset preset,
            LocalDate from,
            LocalDate toInclusive,
            String cursor,
            int limit
    ) {
        TenantId tenantId = tenantContext.currentTenantId();
        CategoryId categoryId = CategoryId.parse(categoryIdRaw);
        Optional<Category> categoryOpt = categoryRepository.findById(tenantId, categoryId);
        if (categoryOpt.isEmpty()) {
            return Optional.empty();
        }
        Category category = categoryOpt.get();
        if (INCOME_SLUG.equals(category.slug())) {
            return Optional.empty();
        }

        InsightsPeriod period = InsightsPeriod.resolve(preset, from, toInclusive, clockPort.today());
        var overview = getInsightsUseCase.execute(preset, from, toInclusive);

        Map<CategoryId, BigDecimal> expenseByCategory = transactionRepository.sumAmountByCategory(
                tenantId,
                period.from(),
                period.toExclusive()
        ).entrySet().stream()
                .filter(e -> e.getValue().signum() < 0)
                .collect(Collectors.toMap(
                        Map.Entry::getKey,
                        e -> e.getValue().abs()
                ));

        BigDecimal totalSpent = expenseByCategory.getOrDefault(categoryId, BigDecimal.ZERO);
        BigDecimal totalExpenses = overview.summary().expenses();
        double share = totalExpenses.signum() > 0
                ? totalSpent.divide(totalExpenses, 4, RoundingMode.HALF_UP).doubleValue()
                : 0;

        LocalDate today = clockPort.today();
        List<YearMonth> months = new ArrayList<>();
        for (int i = 5; i >= 0; i--) {
            months.add(YearMonth.from(today.minusMonths(i)));
        }

        List<MonthlyTotalAggregate> monthlyRows = transactionRepository.sumByMonthForCategory(
                tenantId,
                categoryId,
                months.getFirst().atDay(1),
                period.toExclusive()
        );
        Map<YearMonth, BigDecimal> monthlyMap = monthlyRows.stream()
                .collect(Collectors.toMap(
                        row -> YearMonth.of(row.year(), row.month()),
                        MonthlyTotalAggregate::total
                ));

        List<CategoryInsightResult.MonthlyTotal> monthlyTotals = months.stream()
                .map(ym -> new CategoryInsightResult.MonthlyTotal(
                        ym.toString(),
                        monthlyMap.getOrDefault(ym, BigDecimal.ZERO)
                ))
                .toList();

        LocalDate cursorDate = null;
        var cursorId = (com.sprout.budget.domain.transaction.TransactionId) null;
        if (cursor != null && !cursor.isBlank()) {
            String[] parts = cursor.split("\\|");
            if (parts.length == 2) {
                cursorDate = LocalDate.parse(parts[0]);
                cursorId = com.sprout.budget.domain.transaction.TransactionId.parse(parts[1]);
            }
        }

        List<Transaction> transactions = transactionRepository.findPageFiltered(
                tenantId,
                period.from(),
                period.toExclusive(),
                categoryId,
                cursorDate,
                cursorId,
                limit
        );

        String nextCursor = "";
        if (transactions.size() == limit) {
            Transaction last = transactions.getLast();
            nextCursor = last.transactionDate() + "|" + last.id().value();
        }

        return Optional.of(new CategoryInsightResult(
                categoryId.value().toString(),
                category.name(),
                category.color(),
                period,
                totalSpent,
                share,
                monthlyTotals,
                transactions,
                nextCursor
        ));
    }
}
