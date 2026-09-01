package com.sprout.budget.application.usecase;

import com.sprout.budget.application.insights.InsightsChartMonths;
import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.insights.TransactionSpendMath;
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

        Map<CategoryId, BigDecimal> rawByCategory = transactionRepository.sumAmountByCategory(
                tenantId,
                period.from(),
                period.toExclusive()
        );
        BigDecimal totalSpent = TransactionSpendMath.netExpenseMagnitude(
                rawByCategory.getOrDefault(categoryId, BigDecimal.ZERO)
        );
        BigDecimal totalExpenses = getInsightsUseCase.sumExpenses(
                tenantId,
                period.from(),
                period.toExclusive()
        );
        double share = totalExpenses.signum() > 0
                ? totalSpent.divide(totalExpenses, 4, RoundingMode.HALF_UP).doubleValue()
                : 0;

        List<YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(period, 6);

        List<MonthlyTotalAggregate> monthlyRows = transactionRepository.sumByMonthForCategory(
                tenantId,
                categoryId,
                months.getFirst().atDay(1),
                period.toExclusive()
        );
        Map<YearMonth, BigDecimal> monthlyMap = monthlyRows.stream()
                .collect(Collectors.toMap(
                        row -> YearMonth.of(row.year(), row.month()),
                        row -> TransactionSpendMath.netExpenseMagnitude(row.total())
                ));

        List<CategoryInsightResult.MonthlyTotal> monthlyTotals = months.stream()
                .map(ym -> new CategoryInsightResult.MonthlyTotal(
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

        List<Transaction> transactions = transactionRepository.findPageFiltered(
                tenantId,
                period.from(),
                period.toExclusive(),
                categoryId,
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
