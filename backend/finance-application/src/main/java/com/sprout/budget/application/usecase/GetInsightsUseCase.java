package com.sprout.budget.application.usecase;

import com.sprout.budget.application.insights.InsightsChartMonths;
import com.sprout.budget.application.insights.InsightsPeriod;
import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.insights.TransactionSpendMath;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.InsightsResult;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.DayOfWeek;
import java.time.LocalDate;
import java.time.Month;
import java.time.YearMonth;
import java.time.format.TextStyle;
import java.time.temporal.IsoFields;
import java.time.temporal.TemporalAdjusters;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;

public class GetInsightsUseCase {

    private static final String INCOME_SLUG = "income";

    private final TenantContextPort tenantContext;
    private final CategoryRepository categoryRepository;
    private final TransactionRepository transactionRepository;
    private final ClockPort clockPort;

    public GetInsightsUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository,
            ClockPort clockPort
    ) {
        this.tenantContext = tenantContext;
        this.categoryRepository = categoryRepository;
        this.transactionRepository = transactionRepository;
        this.clockPort = clockPort;
    }

    public BigDecimal sumExpenses(TenantId tenantId, LocalDate from, LocalDate toExclusive) {
        List<Category> categories = categoryRepository.findByTenant(tenantId);
        Map<CategoryId, Category> categoryById = categories.stream()
                .collect(Collectors.toMap(Category::id, c -> c));
        return classifyTotals(tenantId, from, toExclusive, categoryById).expenses();
    }

    public InsightsResult execute(InsightsPreset preset, LocalDate from, LocalDate toInclusive) {
        TenantId tenantId = tenantContext.currentTenantId();
        LocalDate today = clockPort.today();
        InsightsPeriod period = InsightsPeriod.resolve(preset, from, toInclusive, today);

        List<Category> categories = categoryRepository.findByTenant(tenantId);
        Map<CategoryId, Category> categoryById = categories.stream()
                .collect(Collectors.toMap(Category::id, c -> c));
        Optional<CategoryId> incomeCategoryId = categories.stream()
                .filter(c -> INCOME_SLUG.equals(c.slug()))
                .map(Category::id)
                .findFirst();

        TransactionSpendMath.Totals totals = classifyTotals(tenantId, period.from(), period.toExclusive(), categoryById);
        BigDecimal income = totals.income();
        BigDecimal expenses = totals.expenses();
        Map<CategoryId, BigDecimal> expenseByCategory = totals.expenseByCategory();

        long transactionCount = transactionRepository.countInPeriod(
                tenantId,
                period.from(),
                period.toExclusive()
        );

        BigDecimal surplus = income.subtract(expenses);
        BigDecimal savingsRate = income.signum() > 0
                ? surplus.multiply(BigDecimal.valueOf(100))
                        .divide(income, 2, RoundingMode.HALF_UP)
                : null;

        List<InsightsResult.RankedCategory> topCategories = buildTopCategories(expenseByCategory, categoryById);
        List<InsightsResult.RankedMerchant> topMerchants = buildTopMerchants(
                tenantId,
                period.from(),
                period.toExclusive()
        );
        List<InsightsResult.CategoryShare> categoryShares = buildCategoryShares(
                expenseByCategory,
                categoryById,
                expenses
        );
        List<InsightsResult.MonthlyBar> monthlyBars = buildMonthlyBars(
                tenantId,
                period,
                categoryById,
                incomeCategoryId.orElse(null)
        );

        List<InsightsResult.RankedMerchant> topIncomeSources = buildTopIncomeSources(
                tenantId,
                period.from(),
                period.toExclusive(),
                incomeCategoryId.orElse(null)
        );

        InsightsResult.SurplusSection surplusSection = buildSurplusObservation(
                tenantId,
                period,
                expenseByCategory,
                categoryById,
                topIncomeSources
        );

        InsightsResult.TrendsSection trends = buildTrends(
                tenantId,
                period,
                categoryById
        );

        InsightsResult.CompareSection compare = buildCompare(
                tenantId,
                period,
                income,
                expenses,
                surplus,
                expenseByCategory,
                categoryById,
                incomeCategoryId.orElse(null)
        );

        String leadSpend = String.format(
                Locale.US,
                "You spent $%,.0f across %d transactions in %s.",
                expenses.doubleValue(),
                transactionCount,
                periodLabel(period.preset())
        );
        String leadSurplus = savingsRate == null
                ? null
                : savingsRate.signum() >= 0
                        ? String.format(Locale.US, "You kept %d%% of income %s.", savingsRate.intValue(), periodLabel(period.preset()))
                        : String.format(Locale.US, "Spending exceeded income %s.", periodLabel(period.preset()));

        return new InsightsResult(
                period,
                new InsightsResult.Summary(
                        transactionCount,
                        income,
                        expenses,
                        surplus,
                        savingsRate,
                        leadSpend,
                        leadSurplus
                ),
                new InsightsResult.SpendSection(monthlyBars, categoryShares, topCategories, topMerchants),
                surplusSection,
                trends,
                compare
        );
    }

    private List<InsightsResult.RankedCategory> buildTopCategories(
            Map<CategoryId, BigDecimal> expenseByCategory,
            Map<CategoryId, Category> categoryById
    ) {
        List<Map.Entry<CategoryId, BigDecimal>> sorted = expenseByCategory.entrySet().stream()
                .sorted(Map.Entry.<CategoryId, BigDecimal>comparingByValue(Comparator.reverseOrder()))
                .limit(5)
                .toList();
        if (sorted.isEmpty()) {
            return List.of();
        }
        BigDecimal topAmount = sorted.getFirst().getValue();
        List<InsightsResult.RankedCategory> result = new ArrayList<>();
        int rank = 1;
        for (Map.Entry<CategoryId, BigDecimal> entry : sorted) {
            Category category = categoryById.get(entry.getKey());
            result.add(new InsightsResult.RankedCategory(
                    rank++,
                    entry.getKey().value().toString(),
                    category != null ? category.name() : "Uncategorized",
                    entry.getValue(),
                    topAmount.signum() > 0
                            ? entry.getValue().divide(topAmount, 4, RoundingMode.HALF_UP).doubleValue()
                            : 0,
                    paletteName(category)
            ));
        }
        return result;
    }

    private List<InsightsResult.RankedMerchant> buildTopMerchants(
            TenantId tenantId,
            LocalDate start,
            LocalDate endExclusive
    ) {
        var merchants = transactionRepository.sumByMerchant(tenantId, start, endExclusive, 5);
        if (merchants.isEmpty()) {
            return List.of();
        }
        BigDecimal topAmount = TransactionSpendMath.netExpenseMagnitude(merchants.getFirst().total());
        List<InsightsResult.RankedMerchant> result = new ArrayList<>();
        int rank = 1;
        for (var merchant : merchants) {
            BigDecimal amount = TransactionSpendMath.netExpenseMagnitude(merchant.total());
            result.add(new InsightsResult.RankedMerchant(
                    rank++,
                    merchant.merchant(),
                    amount,
                    topAmount.signum() > 0
                            ? amount.divide(topAmount, 4, RoundingMode.HALF_UP).doubleValue()
                            : 0
            ));
        }
        return result;
    }

    private List<InsightsResult.CategoryShare> buildCategoryShares(
            Map<CategoryId, BigDecimal> expenseByCategory,
            Map<CategoryId, Category> categoryById,
            BigDecimal totalExpenses
    ) {
        if (totalExpenses.signum() <= 0) {
            return List.of();
        }
        List<Map.Entry<CategoryId, BigDecimal>> sorted = expenseByCategory.entrySet().stream()
                .sorted(Map.Entry.<CategoryId, BigDecimal>comparingByValue(Comparator.reverseOrder()))
                .toList();

        List<InsightsResult.CategoryShare> shares = new ArrayList<>();
        BigDecimal other = BigDecimal.ZERO;
        for (int i = 0; i < sorted.size(); i++) {
            Map.Entry<CategoryId, BigDecimal> entry = sorted.get(i);
            if (i < 5) {
                Category category = categoryById.get(entry.getKey());
                double percent = entry.getValue()
                        .multiply(BigDecimal.valueOf(100))
                        .divide(totalExpenses, 2, RoundingMode.HALF_UP)
                        .doubleValue();
                shares.add(new InsightsResult.CategoryShare(
                        entry.getKey().value().toString(),
                        category != null ? category.name() : "Uncategorized",
                        entry.getValue(),
                        percent,
                        paletteName(category)
                ));
            } else {
                other = other.add(entry.getValue());
            }
        }
        if (other.signum() > 0) {
            double percent = other.multiply(BigDecimal.valueOf(100))
                    .divide(totalExpenses, 2, RoundingMode.HALF_UP)
                    .doubleValue();
            shares.add(new InsightsResult.CategoryShare(
                    null,
                    "Other",
                    other,
                    percent,
                    "slate"
            ));
        }
        return shares;
    }

    private List<InsightsResult.MonthlyBar> buildMonthlyBars(
            TenantId tenantId,
            InsightsPeriod period,
            Map<CategoryId, Category> categoryById,
            CategoryId incomeCategoryId
    ) {
        List<YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(
                period,
                InsightsChartMonths.chartMaxMonths(period)
        );

        List<MonthlyCategorySpendAggregate> rows = transactionRepository.sumByMonthAndCategory(
                tenantId,
                months.getFirst().atDay(1),
                period.toExclusive()
        );

        Map<CategoryId, BigDecimal> totalsByCategory = new HashMap<>();
        for (MonthlyCategorySpendAggregate row : rows) {
            if (incomeCategoryId != null && incomeCategoryId.equals(row.categoryId())) {
                continue;
            }
            BigDecimal netSpend = TransactionSpendMath.netExpenseMagnitude(row.total());
            if (netSpend.signum() > 0) {
                totalsByCategory.merge(row.categoryId(), netSpend, BigDecimal::add);
            }
        }

        List<CategoryId> topThree = totalsByCategory.entrySet().stream()
                .sorted(Map.Entry.<CategoryId, BigDecimal>comparingByValue(Comparator.reverseOrder()))
                .limit(3)
                .map(Map.Entry::getKey)
                .toList();

        Map<YearMonth, Map<CategoryId, BigDecimal>> byMonth = new HashMap<>();
        for (MonthlyCategorySpendAggregate row : rows) {
            if (incomeCategoryId != null && incomeCategoryId.equals(row.categoryId())) {
                continue;
            }
            BigDecimal netSpend = TransactionSpendMath.netExpenseMagnitude(row.total());
            if (netSpend.signum() == 0) {
                continue;
            }
            YearMonth ym = YearMonth.of(row.year(), row.month());
            byMonth.computeIfAbsent(ym, ignored -> new HashMap<>())
                    .merge(row.categoryId(), netSpend, BigDecimal::add);
        }

        List<InsightsResult.MonthlyBar> bars = new ArrayList<>();
        for (YearMonth ym : months) {
            Map<CategoryId, BigDecimal> monthData = byMonth.getOrDefault(ym, Map.of());
            List<InsightsResult.BarSegment> segments = new ArrayList<>();
            BigDecimal other = BigDecimal.ZERO;

            for (Map.Entry<CategoryId, BigDecimal> entry : monthData.entrySet()) {
                if (topThree.contains(entry.getKey())) {
                    Category category = categoryById.get(entry.getKey());
                    segments.add(new InsightsResult.BarSegment(
                            entry.getKey().value().toString(),
                            category != null ? category.name() : "Other",
                            entry.getValue(),
                            paletteName(category)
                    ));
                } else {
                    other = other.add(entry.getValue());
                }
            }
            if (other.signum() > 0) {
                segments.add(new InsightsResult.BarSegment(null, "Other", other, "expense"));
            }

            String label = Month.of(ym.getMonthValue())
                    .getDisplayName(TextStyle.SHORT, Locale.US);
            bars.add(new InsightsResult.MonthlyBar(
                    ym.toString(),
                    label,
                    segments
            ));
        }
        return bars;
    }

    private InsightsResult.TrendsSection buildTrends(
            TenantId tenantId,
            InsightsPeriod period,
            Map<CategoryId, Category> categoryById
    ) {
        if (period.preset() == InsightsPreset.THIS_MONTH) {
            return buildWeeklyTrends(tenantId, period, categoryById);
        }
        return buildMonthlyTrends(tenantId, period, categoryById);
    }

    private InsightsResult.TrendsSection buildMonthlyTrends(
            TenantId tenantId,
            InsightsPeriod period,
            Map<CategoryId, Category> categoryById
    ) {
        List<YearMonth> months = InsightsChartMonths.lastMonthsWithinPeriod(
                period,
                InsightsChartMonths.chartMaxMonths(period)
        );
        if (months.isEmpty()) {
            return new InsightsResult.TrendsSection("monthly", List.of(), List.of());
        }

        List<MonthlyCategorySpendAggregate> rows = transactionRepository.sumByMonthAndCategory(
                tenantId,
                months.getFirst().atDay(1),
                period.toExclusive()
        );

        Map<YearMonth, Map<CategoryId, BigDecimal>> byMonth = new HashMap<>();
        for (MonthlyCategorySpendAggregate row : rows) {
            YearMonth ym = YearMonth.of(row.year(), row.month());
            byMonth.computeIfAbsent(ym, ignored -> new HashMap<>())
                    .put(row.categoryId(), row.total());
        }

        List<InsightsResult.TrendPoint> spent = new ArrayList<>();
        List<InsightsResult.TrendPoint> saved = new ArrayList<>();
        for (YearMonth ym : months) {
            TransactionSpendMath.Totals totals = TransactionSpendMath.classifyByCategory(
                    byMonth.getOrDefault(ym, Map.of()),
                    categoryById
            );
            spent.add(new InsightsResult.TrendPoint(ym.toString(), totals.expenses()));
            saved.add(new InsightsResult.TrendPoint(
                    ym.toString(),
                    totals.income().subtract(totals.expenses())
            ));
        }
        return new InsightsResult.TrendsSection("monthly", spent, saved);
    }

    private InsightsResult.TrendsSection buildWeeklyTrends(
            TenantId tenantId,
            InsightsPeriod period,
            Map<CategoryId, Category> categoryById
    ) {
        List<WeeklyCategorySpendAggregate> rows = transactionRepository.sumByWeekAndCategory(
                tenantId,
                period.from(),
                period.toExclusive()
        );

        Map<WeekKey, Map<CategoryId, BigDecimal>> byWeek = new HashMap<>();
        for (WeeklyCategorySpendAggregate row : rows) {
            WeekKey key = new WeekKey(row.isoYear(), row.isoWeek());
            byWeek.computeIfAbsent(key, ignored -> new HashMap<>())
                    .put(row.categoryId(), row.total());
        }

        List<WeekKey> weeks = weeksInPeriod(period);
        List<InsightsResult.TrendPoint> spent = new ArrayList<>();
        List<InsightsResult.TrendPoint> saved = new ArrayList<>();
        for (WeekKey week : weeks) {
            TransactionSpendMath.Totals totals = TransactionSpendMath.classifyByCategory(
                    byWeek.getOrDefault(week, Map.of()),
                    categoryById
            );
            String label = week.label();
            spent.add(new InsightsResult.TrendPoint(label, totals.expenses()));
            saved.add(new InsightsResult.TrendPoint(
                    label,
                    totals.income().subtract(totals.expenses())
            ));
        }
        return new InsightsResult.TrendsSection("weekly", spent, saved);
    }

    private static List<WeekKey> weeksInPeriod(InsightsPeriod period) {
        List<WeekKey> weeks = new ArrayList<>();
        LocalDate weekStart = period.from().with(TemporalAdjusters.previousOrSame(DayOfWeek.MONDAY));
        while (weekStart.isBefore(period.toExclusive())) {
            weeks.add(WeekKey.from(weekStart));
            weekStart = weekStart.plusWeeks(1);
        }
        return weeks;
    }

    private record WeekKey(int isoYear, int isoWeek) {
        static WeekKey from(LocalDate date) {
            return new WeekKey(
                    date.get(IsoFields.WEEK_BASED_YEAR),
                    date.get(IsoFields.WEEK_OF_WEEK_BASED_YEAR)
            );
        }

        String label() {
            return isoYear + "-W" + String.format(Locale.US, "%02d", isoWeek);
        }
    }

    private InsightsResult.CompareSection buildCompare(
            TenantId tenantId,
            InsightsPeriod period,
            BigDecimal currentIncome,
            BigDecimal currentExpenses,
            BigDecimal currentSurplus,
            Map<CategoryId, BigDecimal> expenseByCategory,
            Map<CategoryId, Category> categoryById,
            CategoryId incomeCategoryId
    ) {
        InsightsPeriod prior = period.priorPeriod();
        if (prior == null) {
            return InsightsResult.CompareSection.unavailable();
        }

        TransactionSpendMath.Totals priorTotals = classifyTotals(
                tenantId,
                prior.from(),
                prior.toExclusive(),
                categoryById
        );
        BigDecimal priorIncome = priorTotals.income();
        BigDecimal priorExpenses = priorTotals.expenses();
        BigDecimal priorSurplus = priorIncome.subtract(priorExpenses);
        Map<CategoryId, BigDecimal> priorExpenseByCategory = priorTotals.expenseByCategory();

        List<InsightsResult.CategoryDelta> categoryDeltas = buildCategoryDeltas(
                expenseByCategory,
                priorExpenseByCategory,
                categoryById
        );
        List<InsightsResult.IncomeSourceDelta> incomeSourceDeltas = buildIncomeSourceDeltas(
                tenantId,
                period,
                prior,
                incomeCategoryId
        );

        return new InsightsResult.CompareSection(
                true,
                period.compareLabel(),
                new InsightsResult.CompareSide(
                        period.from().toString(),
                        period.toInclusive().toString(),
                        period.label(),
                        currentIncome,
                        currentExpenses,
                        currentSurplus
                ),
                new InsightsResult.CompareSide(
                        prior.from().toString(),
                        prior.toInclusive().toString(),
                        prior.label(),
                        priorIncome,
                        priorExpenses,
                        priorSurplus
                ),
                currentExpenses.subtract(priorExpenses),
                currentSurplus.subtract(priorSurplus),
                categoryDeltas,
                incomeSourceDeltas
        );
    }

    private List<InsightsResult.CategoryDelta> buildCategoryDeltas(
            Map<CategoryId, BigDecimal> currentExpenses,
            Map<CategoryId, BigDecimal> priorExpenses,
            Map<CategoryId, Category> categoryById
    ) {
        List<Map.Entry<CategoryId, BigDecimal>> sorted = currentExpenses.entrySet().stream()
                .sorted(Map.Entry.<CategoryId, BigDecimal>comparingByValue(Comparator.reverseOrder()))
                .limit(5)
                .toList();
        List<InsightsResult.CategoryDelta> result = new ArrayList<>();
        int rank = 1;
        for (Map.Entry<CategoryId, BigDecimal> entry : sorted) {
            Category category = categoryById.get(entry.getKey());
            BigDecimal prior = priorExpenses.getOrDefault(entry.getKey(), BigDecimal.ZERO);
            result.add(new InsightsResult.CategoryDelta(
                    rank++,
                    entry.getKey().value().toString(),
                    category != null ? category.name() : "Uncategorized",
                    entry.getValue(),
                    prior,
                    entry.getValue().subtract(prior),
                    paletteName(category)
            ));
        }
        return result;
    }

    private List<InsightsResult.IncomeSourceDelta> buildIncomeSourceDeltas(
            TenantId tenantId,
            InsightsPeriod current,
            InsightsPeriod prior,
            CategoryId incomeCategoryId
    ) {
        if (incomeCategoryId == null) {
            return List.of();
        }
        List<com.sprout.budget.domain.transaction.MerchantSpendAggregate> currentSources =
                transactionRepository.sumByMerchantForCategory(
                        tenantId,
                        incomeCategoryId,
                        current.from(),
                        current.toExclusive(),
                        5
                );
        Map<String, BigDecimal> priorByMerchant = transactionRepository.sumByMerchantForCategory(
                        tenantId,
                        incomeCategoryId,
                        prior.from(),
                        prior.toExclusive(),
                        50
                ).stream()
                .collect(Collectors.toMap(
                        com.sprout.budget.domain.transaction.MerchantSpendAggregate::merchant,
                        row -> row.total() == null ? BigDecimal.ZERO : row.total(),
                        BigDecimal::add,
                        LinkedHashMap::new
                ));

        List<InsightsResult.IncomeSourceDelta> result = new ArrayList<>();
        int rank = 1;
        for (var source : currentSources) {
            BigDecimal amount = source.total() == null ? BigDecimal.ZERO : source.total();
            BigDecimal priorAmount = priorByMerchant.getOrDefault(source.merchant(), BigDecimal.ZERO);
            result.add(new InsightsResult.IncomeSourceDelta(
                    rank++,
                    source.merchant(),
                    amount,
                    priorAmount,
                    amount.subtract(priorAmount)
            ));
        }
        return result;
    }

    private List<InsightsResult.RankedMerchant> buildTopIncomeSources(
            TenantId tenantId,
            LocalDate start,
            LocalDate endExclusive,
            CategoryId incomeCategoryId
    ) {
        if (incomeCategoryId == null) {
            return List.of();
        }
        var sources = transactionRepository.sumByMerchantForCategory(
                tenantId,
                incomeCategoryId,
                start,
                endExclusive,
                5
        );
        if (sources.isEmpty()) {
            return List.of();
        }
        BigDecimal topAmount = sources.getFirst().total() == null
                ? BigDecimal.ZERO
                : sources.getFirst().total();
        List<InsightsResult.RankedMerchant> result = new ArrayList<>();
        int rank = 1;
        for (var source : sources) {
            BigDecimal amount = source.total() == null ? BigDecimal.ZERO : source.total();
            result.add(new InsightsResult.RankedMerchant(
                    rank++,
                    source.merchant(),
                    amount,
                    topAmount.signum() > 0
                            ? amount.divide(topAmount, 4, RoundingMode.HALF_UP).doubleValue()
                            : 0
            ));
        }
        return result;
    }

    private InsightsResult.SurplusSection buildSurplusObservation(
            TenantId tenantId,
            InsightsPeriod period,
            Map<CategoryId, BigDecimal> currentExpenses,
            Map<CategoryId, Category> categoryById,
            List<InsightsResult.RankedMerchant> topIncomeSources
    ) {
        InsightsPeriod prior = period.priorPeriod();
        if (prior == null) {
            return new InsightsResult.SurplusSection(null, null, null, topIncomeSources);
        }

        Map<CategoryId, BigDecimal> priorExpenses = transactionRepository.sumAmountByCategory(
                tenantId,
                prior.from(),
                prior.toExclusive()
        ).entrySet().stream()
                .collect(Collectors.toMap(
                        Map.Entry::getKey,
                        e -> TransactionSpendMath.netExpenseMagnitude(e.getValue()),
                        BigDecimal::add,
                        LinkedHashMap::new
                ));

        CategoryId bestCategory = null;
        BigDecimal bestDelta = BigDecimal.ZERO;
        for (CategoryId categoryId : currentExpenses.keySet()) {
            Category category = categoryById.get(categoryId);
            if (category != null && INCOME_SLUG.equals(category.slug())) {
                continue;
            }
            BigDecimal current = currentExpenses.getOrDefault(categoryId, BigDecimal.ZERO);
            BigDecimal priorAmount = priorExpenses.getOrDefault(categoryId, BigDecimal.ZERO);
            BigDecimal delta = current.subtract(priorAmount);
            if (delta.compareTo(bestDelta) > 0) {
                bestDelta = delta;
                bestCategory = categoryId;
            }
        }

        if (bestCategory == null || bestDelta.compareTo(BigDecimal.ONE) < 0) {
            return new InsightsResult.SurplusSection(null, null, null, topIncomeSources);
        }

        Category category = categoryById.get(bestCategory);
        String name = category != null ? category.name() : "Spending";
        String observation = String.format(
                Locale.US,
                "%s is up $%,.0f vs the prior period.",
                name,
                bestDelta.doubleValue()
        );
        return new InsightsResult.SurplusSection(observation, name, bestDelta, topIncomeSources);
    }

    private TransactionSpendMath.Totals classifyTotals(
            TenantId tenantId,
            LocalDate from,
            LocalDate toExclusive,
            Map<CategoryId, Category> categoryById
    ) {
        Map<CategoryId, BigDecimal> rawByCategory = transactionRepository.sumAmountByCategory(
                tenantId,
                from,
                toExclusive
        );
        BigDecimal uncategorized = transactionRepository.sumUncategorizedAmount(tenantId, from, toExclusive);
        if (uncategorized.signum() != 0) {
            rawByCategory.put(GetCategorySummariesUseCase.UNCATEGORIZED_ID, uncategorized);
        }
        return TransactionSpendMath.classifyByCategory(rawByCategory, categoryById);
    }

    private static String paletteName(Category category) {
        if (category == null || category.color() == null) {
            return "gold";
        }
        String color = category.color().toLowerCase(Locale.ROOT);
        if (color.contains("00897") || color.contains("4caf50")) {
            return "income";
        }
        if (color.contains("9c27") || color.contains("673a")) {
            return "plum";
        }
        if (color.contains("607d") || color.contains("2196")) {
            return "slate";
        }
        if (color.contains("f443") || color.contains("ff5722")) {
            return "expense";
        }
        return "navy";
    }

    private static String periodLabel(InsightsPreset preset) {
        return switch (preset) {
            case THIS_MONTH -> "this month";
            case TRAILING_12_MONTHS -> "the last 12 months";
            case ALL_TIME -> "all time";
            case TRAILING_30_DAYS -> "the last 30 days";
            case CUSTOM -> "this period";
        };
    }
}
