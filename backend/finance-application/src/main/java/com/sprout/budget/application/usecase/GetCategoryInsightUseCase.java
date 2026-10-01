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
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

public class GetCategoryInsightUseCase {

    private static final String INCOME_SLUG = "income";
    private static final String UNCATEGORIZED_SLUG = "uncategorized";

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
        InsightsPeriod period = InsightsPeriod.resolve(preset, from, toInclusive, clockPort.today());

        if (isUncategorizedCategoryId(categoryIdRaw)) {
            return Optional.of(buildUncategorizedResult(tenantId, period, cursor, limit));
        }

        CategoryId categoryId = CategoryId.parse(categoryIdRaw);
        Optional<Category> categoryOpt = categoryRepository.findById(tenantId, categoryId);
        if (categoryOpt.isEmpty()) {
            return Optional.empty();
        }
        Category category = categoryOpt.get();
        if (INCOME_SLUG.equals(category.slug())) {
            return Optional.empty();
        }
        if (UNCATEGORIZED_SLUG.equals(category.slug())) {
            return Optional.of(buildUncategorizedResult(tenantId, period, cursor, limit));
        }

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

        List<CategoryInsightResult.MonthlyTotal> monthlyTotals = buildMonthlyTotals(
                tenantId,
                period,
                transactionRepository.sumByMonthForCategory(
                        tenantId,
                        categoryId,
                        chartStart(period),
                        period.toExclusive()
                )
        );

        int pageSize = Math.min(Math.max(limit, 1), 100);
        CursorParts cursorParts = parseCursor(cursor);

        List<Transaction> transactions = transactionRepository.findPageFiltered(
                tenantId,
                period.from(),
                period.toExclusive(),
                categoryId,
                cursorParts.date(),
                cursorParts.id(),
                pageSize + 1
        );

        PagedTransactions paged = pageTransactions(transactions, pageSize);

        return Optional.of(new CategoryInsightResult(
                categoryId.value().toString(),
                category.name(),
                category.color(),
                period,
                totalSpent,
                share,
                monthlyTotals,
                paged.transactions(),
                paged.nextCursor()
        ));
    }

    private CategoryInsightResult buildUncategorizedResult(
            TenantId tenantId,
            InsightsPeriod period,
            String cursor,
            int limit
    ) {
        BigDecimal totalSpent = TransactionSpendMath.netExpenseMagnitude(
                transactionRepository.sumUncategorizedAmount(
                        tenantId,
                        period.from(),
                        period.toExclusive()
                )
        );
        BigDecimal totalExpenses = getInsightsUseCase.sumExpenses(
                tenantId,
                period.from(),
                period.toExclusive()
        );
        double share = totalExpenses.signum() > 0
                ? totalSpent.divide(totalExpenses, 4, RoundingMode.HALF_UP).doubleValue()
                : 0;

        List<CategoryInsightResult.MonthlyTotal> monthlyTotals = buildMonthlyTotals(
                tenantId,
                period,
                transactionRepository.sumByMonthForUncategorized(
                        tenantId,
                        chartStart(period),
                        period.toExclusive()
                )
        );

        int pageSize = Math.min(Math.max(limit, 1), 100);
        CursorParts cursorParts = parseCursor(cursor);

        List<Transaction> transactions = transactionRepository.findNeedsReviewPage(
                tenantId,
                period.from(),
                period.toExclusive(),
                cursorParts.date(),
                cursorParts.id(),
                pageSize + 1
        );

        PagedTransactions paged = pageTransactions(transactions, pageSize);

        return new CategoryInsightResult(
                GetCategorySummariesUseCase.UNCATEGORIZED_ID.value().toString(),
                "Uncategorized",
                "#9E9E9E",
                period,
                totalSpent,
                share,
                monthlyTotals,
                paged.transactions(),
                paged.nextCursor()
        );
    }

    private static boolean isUncategorizedCategoryId(String categoryIdRaw) {
        if (categoryIdRaw == null || categoryIdRaw.isBlank()) {
            return false;
        }
        if (UNCATEGORIZED_SLUG.equalsIgnoreCase(categoryIdRaw)) {
            return true;
        }
        return GetCategorySummariesUseCase.UNCATEGORIZED_ID.value().toString().equals(categoryIdRaw);
    }

    private List<CategoryInsightResult.MonthlyTotal> buildMonthlyTotals(
            TenantId tenantId,
            InsightsPeriod period,
            List<MonthlyTotalAggregate> monthlyRows
    ) {
        List<YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(
                period,
                InsightsChartMonths.chartMaxMonths(period)
        );
        Map<YearMonth, BigDecimal> monthlyMap = monthlyRows.stream()
                .collect(Collectors.toMap(
                        row -> YearMonth.of(row.year(), row.month()),
                        row -> TransactionSpendMath.netExpenseMagnitude(row.total())
                ));

        return months.stream()
                .map(ym -> new CategoryInsightResult.MonthlyTotal(
                        ym.toString(),
                        monthlyMap.getOrDefault(ym, BigDecimal.ZERO)
                ))
                .toList();
    }

    private static LocalDate chartStart(InsightsPeriod period) {
        List<YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(
                period,
                InsightsChartMonths.chartMaxMonths(period)
        );
        return months.getFirst().atDay(1);
    }

    private static CursorParts parseCursor(String cursor) {
        if (cursor == null || cursor.isBlank()) {
            return new CursorParts(null, null);
        }
        String[] parts = cursor.split("\\|");
        if (parts.length != 2) {
            throw new IllegalArgumentException("Invalid cursor");
        }
        try {
            return new CursorParts(
                    LocalDate.parse(parts[0]),
                    com.sprout.budget.domain.transaction.TransactionId.parse(parts[1])
            );
        } catch (RuntimeException ex) {
            throw new IllegalArgumentException("Invalid cursor");
        }
    }

    private static PagedTransactions pageTransactions(List<Transaction> transactions, int pageSize) {
        String nextCursor = "";
        if (transactions.size() > pageSize) {
            Transaction last = transactions.get(pageSize - 1);
            nextCursor = last.transactionDate() + "|" + last.id().value();
            transactions = transactions.subList(0, pageSize);
        }
        return new PagedTransactions(transactions, nextCursor);
    }

    private record CursorParts(LocalDate date, com.sprout.budget.domain.transaction.TransactionId id) {
    }

    private record PagedTransactions(List<Transaction> transactions, String nextCursor) {
    }
}
