package com.sprout.budget.application.usecase;

import com.sprout.budget.application.insights.TransactionSpendMath;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.CategorySummaryItem;
import com.sprout.budget.application.result.CategorySummaryResult;
import com.sprout.budget.domain.category.BudgetStatus;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

public class GetCategorySummariesUseCase {

    private static final String INCOME_SLUG = "income";
    private static final String UNCATEGORIZED_SLUG = "uncategorized";
    static final CategoryId UNCATEGORIZED_ID =
            CategoryId.parse("00000000-0000-0000-0000-000000000001");

    private final TenantContextPort tenantContext;
    private final CategoryRepository categoryRepository;
    private final TransactionRepository transactionRepository;

    public GetCategorySummariesUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository
    ) {
        this.tenantContext = tenantContext;
        this.categoryRepository = categoryRepository;
        this.transactionRepository = transactionRepository;
    }

    public CategorySummaryResult execute(YearMonth month) {
        TenantId tenantId = tenantContext.currentTenantId();
        LocalDate periodStart = month.atDay(1);
        LocalDate periodEnd = month.plusMonths(1).atDay(1);

        List<Category> categories = categoryRepository.findByTenant(tenantId);
        Map<CategoryId, BigDecimal> spendByCategory = transactionRepository.sumAmountByCategory(
                tenantId,
                periodStart,
                periodEnd
        );

        List<CategorySummaryItem> items = new ArrayList<>();
        for (Category category : categories) {
            items.add(toSummaryItem(category, spendByCategory));
        }

        BigDecimal uncategorizedNet = transactionRepository.sumUncategorizedAmount(
                tenantId,
                periodStart,
                periodEnd
        );
        BigDecimal uncategorizedSpent = TransactionSpendMath.netExpenseMagnitude(uncategorizedNet);
        if (uncategorizedSpent.signum() > 0) {
            items.add(uncategorizedSummaryItem(tenantId, uncategorizedSpent));
        }

        return new CategorySummaryResult(month, periodStart, periodEnd, items);
    }

    private CategorySummaryItem toSummaryItem(
            Category category,
            Map<CategoryId, BigDecimal> spendByCategory
    ) {
        BigDecimal spent = INCOME_SLUG.equals(category.slug())
                ? BigDecimal.ZERO
                : TransactionSpendMath.netExpenseMagnitude(
                        spendByCategory.getOrDefault(category.id(), BigDecimal.ZERO)
                );
        BudgetStatus.Evaluation evaluation = BudgetStatus.evaluate(spent, category.monthlyBudget());
        return new CategorySummaryItem(
                category,
                spent,
                evaluation.remaining(),
                evaluation.overAmount(),
                evaluation.status()
        );
    }

    private static CategorySummaryItem uncategorizedSummaryItem(TenantId tenantId, BigDecimal spent) {
        Category uncategorized = new Category(
                UNCATEGORIZED_ID,
                tenantId,
                UNCATEGORIZED_SLUG,
                "Uncategorized",
                "help_outline",
                "#9E9E9E",
                Integer.MAX_VALUE,
                true,
                null,
                Instant.EPOCH
        );
        return new CategorySummaryItem(
                uncategorized,
                spent,
                null,
                null,
                BudgetStatus.OK
        );
    }
}
