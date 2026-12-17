package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.TransactionJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.PersistenceMapper;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantSpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyCategorySpendAggregate;
import com.sprout.budget.domain.transaction.MonthlyTotalAggregate;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
import com.sprout.budget.domain.transaction.WeeklyCategorySpendAggregate;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

@Repository
public class JpaTransactionRepository implements TransactionRepository {

    private final TransactionJpaRepository jpaRepository;

    public JpaTransactionRepository(TransactionJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Transaction save(Transaction transaction) {
        return PersistenceMapper.toDomain(
                jpaRepository.save(PersistenceMapper.toEntity(transaction))
        );
    }

    @Override
    public Optional<Transaction> findById(TenantId tenantId, TransactionId id) {
        return jpaRepository.findByTenantIdAndId(tenantId.value(), id.value())
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public Optional<Transaction> findByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
        return findAllByDedupeFingerprint(tenantId, fingerprint).stream().findFirst();
    }

    @Override
    public List<Transaction> findAllByDedupeFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
        return jpaRepository.findAllByTenantIdAndDedupeFingerprint(tenantId.value(), fingerprint.value())
                .stream()
                .map(PersistenceMapper::toDomain)
                .toList();
    }

    @Override
    public Optional<Transaction> findByExternalId(TenantId tenantId, String externalId) {
        if (externalId == null || externalId.isBlank()) {
            return Optional.empty();
        }
        return jpaRepository.findByTenantIdAndExternalId(tenantId.value(), externalId)
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public Optional<Transaction> findByWalletLegacyFingerprint(TenantId tenantId, DedupeFingerprint fingerprint) {
        return jpaRepository.findByTenantIdAndWalletLegacyFingerprint(tenantId.value(), fingerprint.value())
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public List<Transaction> findPage(
            TenantId tenantId,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    ) {
        UUID tenantUuid = tenantId.value();
        PageRequest page = PageRequest.of(0, limit);

        List<com.sprout.budget.adapters.persistence.entity.TransactionEntity> entities;
        if (cursorDate == null || cursorId == null) {
            entities = jpaRepository.findByTenantIdOrderByTransactionDateDescIdDesc(tenantUuid, page);
        } else {
            entities = jpaRepository.findPageAfterCursor(
                    tenantUuid,
                    cursorDate,
                    cursorId.value(),
                    page
            );
        }

        return entities.stream().map(PersistenceMapper::toDomain).toList();
    }

    @Override
    public List<Transaction> findPageInPeriod(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    ) {
        UUID tenantUuid = tenantId.value();
        PageRequest page = PageRequest.of(0, limit);

        List<com.sprout.budget.adapters.persistence.entity.TransactionEntity> entities;
        if (cursorDate == null || cursorId == null) {
            entities = jpaRepository.findByTenantIdAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
                    tenantUuid,
                    startInclusive,
                    endExclusive,
                    page
            );
        } else {
            entities = jpaRepository.findPageInPeriodAfterCursor(
                    tenantUuid,
                    startInclusive,
                    endExclusive,
                    cursorDate,
                    cursorId.value(),
                    page
            );
        }

        return entities.stream().map(PersistenceMapper::toDomain).toList();
    }

    @Override
    public List<Transaction> findNeedsReviewPage(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    ) {
        UUID tenantUuid = tenantId.value();
        PageRequest page = PageRequest.of(0, limit);

        List<com.sprout.budget.adapters.persistence.entity.TransactionEntity> entities;
        if (startInclusive != null && endExclusive != null) {
            if (cursorDate == null || cursorId == null) {
                entities = jpaRepository
                        .findByTenantIdAndCategoryIdIsNullAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
                                tenantUuid,
                                startInclusive,
                                endExclusive,
                                page
                        );
            } else {
                entities = jpaRepository.findNeedsReviewInPeriodAfterCursor(
                        tenantUuid,
                        startInclusive,
                        endExclusive,
                        cursorDate,
                        cursorId.value(),
                        page
                );
            }
        } else if (cursorDate == null || cursorId == null) {
            entities = jpaRepository.findByTenantIdAndCategoryIdIsNullOrderByTransactionDateDescIdDesc(
                    tenantUuid,
                    page
            );
        } else {
            entities = jpaRepository.findNeedsReviewPageAfterCursor(
                    tenantUuid,
                    cursorDate,
                    cursorId.value(),
                    page
            );
        }

        return entities.stream().map(PersistenceMapper::toDomain).toList();
    }

    @Override
    public long countNeedsReview(TenantId tenantId) {
        return jpaRepository.countByTenantIdAndCategoryIdIsNull(tenantId.value());
    }

    @Override
    public long countNeedsReview(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
        return jpaRepository.countNeedsReviewInPeriod(tenantId.value(), startInclusive, endExclusive);
    }

    @Override
    public long countByTenant(TenantId tenantId) {
        return jpaRepository.countByTenantId(tenantId.value());
    }

    @Override
    public long countByCategory(TenantId tenantId, CategoryId categoryId) {
        return jpaRepository.countByTenantIdAndCategoryId(tenantId.value(), categoryId.value());
    }

    @Override
    public Map<CategoryId, BigDecimal> sumAmountByCategory(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        Map<CategoryId, BigDecimal> totals = new HashMap<>();
        jpaRepository.sumAmountByCategory(tenantId.value(), startInclusive, endExclusive)
                .forEach(row -> totals.put(
                        CategoryId.of(row.getCategoryId()),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ));
        return totals;
    }

    @Override
    public BigDecimal sumUncategorizedAmount(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        BigDecimal total = jpaRepository.sumUncategorizedAmount(
                tenantId.value(),
                startInclusive,
                endExclusive
        );
        return total == null ? BigDecimal.ZERO : total;
    }

    @Override
    public long countInPeriod(TenantId tenantId, LocalDate startInclusive, LocalDate endExclusive) {
        return jpaRepository.countInPeriod(tenantId.value(), startInclusive, endExclusive);
    }

    @Override
    public List<MerchantSpendAggregate> sumByMerchant(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            int limit
    ) {
        return jpaRepository.sumByMerchant(
                tenantId.value(),
                startInclusive,
                endExclusive,
                PageRequest.of(0, limit)
        ).stream()
                .map(row -> new MerchantSpendAggregate(
                        row.getMerchant(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MerchantSpendAggregate> sumByMerchantForCategory(
            TenantId tenantId,
            CategoryId categoryId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            int limit
    ) {
        return jpaRepository.sumByMerchantForCategory(
                tenantId.value(),
                categoryId.value(),
                startInclusive,
                endExclusive,
                PageRequest.of(0, limit)
        ).stream()
                .map(row -> new MerchantSpendAggregate(
                        row.getMerchant(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MonthlyCategorySpendAggregate> sumByMonthAndCategory(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        return jpaRepository.sumByMonthAndCategory(tenantId.value(), startInclusive, endExclusive)
                .stream()
                .map(row -> new MonthlyCategorySpendAggregate(
                        row.getYear(),
                        row.getMonth(),
                        CategoryId.of(row.getCategoryId()),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MonthlyTotalAggregate> sumByMonthForCategory(
            TenantId tenantId,
            CategoryId categoryId,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        return jpaRepository.sumByMonthForCategory(
                tenantId.value(),
                categoryId.value(),
                startInclusive,
                endExclusive
        ).stream()
                .map(row -> new MonthlyTotalAggregate(
                        row.getYear(),
                        row.getMonth(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MonthlyTotalAggregate> sumByMonthForUncategorized(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        return jpaRepository.sumByMonthForUncategorized(
                tenantId.value(),
                startInclusive,
                endExclusive
        ).stream()
                .map(row -> new MonthlyTotalAggregate(
                        row.getYear(),
                        row.getMonth(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MonthlyTotalAggregate> sumExpensesByMonth(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            CategoryId incomeCategoryId
    ) {
        UUID incomeUuid = incomeCategoryId != null ? incomeCategoryId.value() : null;
        return jpaRepository.sumExpensesByMonth(
                tenantId.value(),
                incomeUuid,
                startInclusive,
                endExclusive
        ).stream()
                .map(row -> new MonthlyTotalAggregate(
                        row.getYear(),
                        row.getMonth(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MonthlyTotalAggregate> sumIncomeByMonth(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            CategoryId incomeCategoryId
    ) {
        if (incomeCategoryId == null) {
            return List.of();
        }
        return jpaRepository.sumIncomeByMonth(
                tenantId.value(),
                incomeCategoryId.value(),
                startInclusive,
                endExclusive
        ).stream()
                .map(row -> new MonthlyTotalAggregate(
                        row.getYear(),
                        row.getMonth(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<WeeklyCategorySpendAggregate> sumByWeekAndCategory(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        return jpaRepository.sumByWeekAndCategory(tenantId.value(), startInclusive, endExclusive)
                .stream()
                .map(row -> new WeeklyCategorySpendAggregate(
                        row.getIsoYear(),
                        row.getIsoWeek(),
                        CategoryId.of(row.getCategoryId()),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public List<MonthlyTotalAggregate> sumByMonthForMerchant(
            TenantId tenantId,
            String normalizedMerchant,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        return jpaRepository.sumByMonthForMerchant(
                tenantId.value(),
                normalizedMerchant,
                startInclusive,
                endExclusive
        ).stream()
                .map(row -> new MonthlyTotalAggregate(
                        row.getYear(),
                        row.getMonth(),
                        row.getTotal() == null ? BigDecimal.ZERO : row.getTotal()
                ))
                .toList();
    }

    @Override
    public long countByMerchant(
            TenantId tenantId,
            String normalizedMerchant,
            LocalDate startInclusive,
            LocalDate endExclusive
    ) {
        return jpaRepository.countByMerchant(
                tenantId.value(),
                normalizedMerchant,
                startInclusive,
                endExclusive
        );
    }

    @Override
    public List<Transaction> findPageFilteredByMerchant(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            String normalizedMerchant,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    ) {
        PageRequest page = PageRequest.of(0, limit);
        UUID tenantUuid = tenantId.value();

        List<com.sprout.budget.adapters.persistence.entity.TransactionEntity> entities;
        if (cursorDate == null || cursorId == null) {
            entities = jpaRepository
                    .findByTenantIdAndNormalizedMerchantAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
                            tenantUuid,
                            normalizedMerchant,
                            startInclusive,
                            endExclusive,
                            page
                    );
        } else {
            entities = jpaRepository.findPageFilteredByMerchantAfterCursor(
                    tenantUuid,
                    normalizedMerchant,
                    startInclusive,
                    endExclusive,
                    cursorDate,
                    cursorId.value(),
                    page
            );
        }
        return entities.stream().map(PersistenceMapper::toDomain).toList();
    }

    @Override
    public List<Transaction> findPageFiltered(
            TenantId tenantId,
            LocalDate startInclusive,
            LocalDate endExclusive,
            CategoryId categoryId,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    ) {
        PageRequest page = PageRequest.of(0, limit);
        UUID tenantUuid = tenantId.value();
        UUID categoryUuid = categoryId.value();

        List<com.sprout.budget.adapters.persistence.entity.TransactionEntity> entities;
        if (cursorDate == null || cursorId == null) {
            entities = jpaRepository.findByTenantIdAndCategoryIdAndTransactionDateGreaterThanEqualAndTransactionDateLessThanOrderByTransactionDateDescIdDesc(
                    tenantUuid,
                    categoryUuid,
                    startInclusive,
                    endExclusive,
                    page
            );
        } else {
            entities = jpaRepository.findPageFilteredAfterCursor(
                    tenantUuid,
                    categoryUuid,
                    startInclusive,
                    endExclusive,
                    cursorDate,
                    cursorId.value(),
                    page
            );
        }
        return entities.stream().map(PersistenceMapper::toDomain).toList();
    }

    @Override
    @Transactional
    public boolean delete(TenantId tenantId, TransactionId id) {
        return jpaRepository.deleteByTenantIdAndId(tenantId.value(), id.value()) > 0;
    }
}
