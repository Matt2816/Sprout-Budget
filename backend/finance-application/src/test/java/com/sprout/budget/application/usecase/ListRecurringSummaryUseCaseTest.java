package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.RecurringSummaryResult;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.recurring.RecurringFrequency;
import com.sprout.budget.domain.recurring.RecurringId;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import com.sprout.budget.domain.recurring.RecurringType;
import com.sprout.budget.domain.tenant.TenantId;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.time.YearMonth;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;

class ListRecurringSummaryUseCaseTest {

    private static final TenantId TENANT = TenantId.BOOTSTRAP;

    @Test
    void projectsMonthlyInAndOutForActiveRulesOnly() {
        StubRecurringRepository recurringRepository = new StubRecurringRepository();
        recurringRepository.items.add(recurring(
                RecurringType.INCOME,
                new BigDecimal("3200.00"),
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 7, 1),
                true
        ));
        recurringRepository.items.add(recurring(
                RecurringType.EXPENSE,
                new BigDecimal("1450.00"),
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 7, 3),
                true
        ));
        recurringRepository.items.add(recurring(
                RecurringType.EXPENSE,
                new BigDecimal("12.00"),
                RecurringFrequency.WEEKLY,
                LocalDate.of(2026, 7, 1),
                true
        ));
        recurringRepository.items.add(recurring(
                RecurringType.INCOME,
                new BigDecimal("1200.00"),
                RecurringFrequency.BI_WEEKLY,
                LocalDate.of(2026, 7, 3),
                true
        ));
        recurringRepository.items.add(recurring(
                RecurringType.EXPENSE,
                new BigDecimal("99.00"),
                RecurringFrequency.MONTHLY,
                LocalDate.of(2026, 7, 1),
                false
        ));

        ListRecurringSummaryUseCase useCase = new ListRecurringSummaryUseCase(
                () -> TENANT,
                recurringRepository,
                new EmptyCategoryRepository()
        );

        RecurringSummaryResult result = useCase.execute(YearMonth.of(2026, 7));

        assertEquals(new BigDecimal("3200.00").add(new BigDecimal("1200.00").multiply(new BigDecimal("3"))),
                result.monthlyRecurringIn());
        assertEquals(new BigDecimal("1450.00").add(new BigDecimal("12.00").multiply(new BigDecimal("5"))),
                result.monthlyRecurringOut());
        assertEquals(5, result.items().size());
        assertFalse(result.items().stream().allMatch(item -> item.recurring().active()));
    }

    private static RecurringTransaction recurring(
            RecurringType type,
            BigDecimal amount,
            RecurringFrequency frequency,
            LocalDate anchor,
            boolean active
    ) {
        Instant now = Instant.parse("2026-06-01T00:00:00Z");
        return new RecurringTransaction(
                RecurringId.generate(),
                TENANT,
                type,
                "Test",
                amount,
                "CAD",
                frequency,
                anchor,
                anchor,
                null,
                active,
                null,
                now,
                now
        );
    }

    private static final class StubRecurringRepository implements RecurringTransactionRepository {
        private final List<RecurringTransaction> items = new ArrayList<>();

        @Override
        public RecurringTransaction save(RecurringTransaction recurring) {
            items.add(recurring);
            return recurring;
        }

        @Override
        public Optional<RecurringTransaction> findById(TenantId tenantId, RecurringId id) {
            return Optional.empty();
        }

        @Override
        public List<RecurringTransaction> findActiveByTenant(TenantId tenantId) {
            return items.stream().filter(RecurringTransaction::active).toList();
        }

        @Override
        public List<RecurringTransaction> findAllByTenant(TenantId tenantId) {
            return List.copyOf(items);
        }

        @Override
        public List<TenantId> findTenantIdsWithDue(LocalDate asOfDate) {
            return List.of();
        }

        @Override
        public List<RecurringTransaction> findDueForProcessing(LocalDate asOfDate, int limit) {
            return List.of();
        }
    }

    private static final class EmptyCategoryRepository implements CategoryRepository {
        @Override
        public List<Category> findByTenant(TenantId tenantId) {
            return List.of();
        }

        @Override
        public Optional<Category> findById(TenantId tenantId, CategoryId categoryId) {
            return Optional.empty();
        }

        @Override
        public Optional<Category> findBySlug(TenantId tenantId, String slug) {
            return Optional.empty();
        }

        @Override
        public Optional<Category> findByNameIgnoreCase(TenantId tenantId, String name) {
            return Optional.empty();
        }

        @Override
        public Category save(Category category) {
            return category;
        }

        @Override
        public boolean delete(TenantId tenantId, CategoryId categoryId) {
            return false;
        }
    }
}
