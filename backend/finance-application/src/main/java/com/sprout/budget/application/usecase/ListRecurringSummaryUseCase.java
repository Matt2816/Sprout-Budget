package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.RecurringListItem;
import com.sprout.budget.application.result.RecurringSummaryResult;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.recurring.RecurringType;
import com.sprout.budget.domain.service.RecurrenceSchedule;
import com.sprout.budget.domain.tenant.TenantId;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

public class ListRecurringSummaryUseCase {

    private final TenantContextPort tenantContext;
    private final RecurringTransactionRepository recurringRepository;
    private final CategoryRepository categoryRepository;

    public ListRecurringSummaryUseCase(
            TenantContextPort tenantContext,
            RecurringTransactionRepository recurringRepository,
            CategoryRepository categoryRepository
    ) {
        this.tenantContext = tenantContext;
        this.recurringRepository = recurringRepository;
        this.categoryRepository = categoryRepository;
    }

    public RecurringSummaryResult execute(YearMonth month) {
        TenantId tenantId = tenantContext.currentTenantId();
        LocalDate periodStart = month.atDay(1);
        LocalDate periodEnd = month.plusMonths(1).atDay(1);

        List<RecurringTransaction> all = recurringRepository.findAllByTenant(tenantId);
        Map<UUID, Category> categoriesById = categoryRepository.findByTenant(tenantId).stream()
                .collect(Collectors.toMap(c -> c.id().value(), c -> c));

        BigDecimal monthlyIn = BigDecimal.ZERO;
        BigDecimal monthlyOut = BigDecimal.ZERO;

        for (RecurringTransaction recurring : all) {
            if (!recurring.active()) {
                continue;
            }
            List<LocalDate> scheduled = RecurrenceSchedule.scheduledDatesInRange(
                    recurring.anchorDate(),
                    recurring.frequency(),
                    periodStart,
                    periodEnd
            );
            BigDecimal contribution = recurring.amount().multiply(BigDecimal.valueOf(scheduled.size()));
            if (recurring.type() == RecurringType.INCOME) {
                monthlyIn = monthlyIn.add(contribution);
            } else {
                monthlyOut = monthlyOut.add(contribution);
            }
        }

        List<RecurringListItem> items = all.stream()
                .map(recurring -> toListItem(recurring, categoriesById))
                .toList();

        return new RecurringSummaryResult(
                month,
                periodStart,
                periodEnd,
                monthlyIn,
                monthlyOut,
                items
        );
    }

    private RecurringListItem toListItem(
            RecurringTransaction recurring,
            Map<UUID, Category> categoriesById
    ) {
        Category category = recurring.categoryId() == null
                ? null
                : categoriesById.get(recurring.categoryId().value());
        String categoryName = category == null ? null : category.name();
        String categorySlug = category == null ? null : category.slug();
        return new RecurringListItem(recurring, categoryName, categorySlug);
    }
}
