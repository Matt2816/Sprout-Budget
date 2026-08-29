package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.TransactionJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.PersistenceMapper;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionId;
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
        return jpaRepository.findByTenantIdAndDedupeFingerprint(tenantId.value(), fingerprint.value())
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
    public List<Transaction> findNeedsReviewPage(
            TenantId tenantId,
            LocalDate cursorDate,
            TransactionId cursorId,
            int limit
    ) {
        UUID tenantUuid = tenantId.value();
        PageRequest page = PageRequest.of(0, limit);

        List<com.sprout.budget.adapters.persistence.entity.TransactionEntity> entities;
        if (cursorDate == null || cursorId == null) {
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
    @Transactional
    public boolean delete(TenantId tenantId, TransactionId id) {
        return jpaRepository.deleteByTenantIdAndId(tenantId.value(), id.value()) > 0;
    }
}
