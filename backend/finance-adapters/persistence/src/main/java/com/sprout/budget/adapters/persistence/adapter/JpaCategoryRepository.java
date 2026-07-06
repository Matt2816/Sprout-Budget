package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.CategoryJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.PersistenceMapper;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;

@Repository
public class JpaCategoryRepository implements CategoryRepository {

    private final CategoryJpaRepository jpaRepository;

    public JpaCategoryRepository(CategoryJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public List<Category> findByTenant(TenantId tenantId) {
        return jpaRepository.findByTenantIdOrderBySortOrderAsc(tenantId.value()).stream()
                .map(PersistenceMapper::toDomain)
                .toList();
    }

    @Override
    public Optional<Category> findById(TenantId tenantId, CategoryId categoryId) {
        return jpaRepository.findByTenantIdAndId(tenantId.value(), categoryId.value())
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public Optional<Category> findBySlug(TenantId tenantId, String slug) {
        return jpaRepository.findByTenantIdAndSlug(tenantId.value(), slug)
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public Optional<Category> findByNameIgnoreCase(TenantId tenantId, String name) {
        return jpaRepository.findByTenantIdAndNameIgnoreCase(tenantId.value(), name)
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public Category save(Category category) {
        return PersistenceMapper.toDomain(
                jpaRepository.save(PersistenceMapper.toEntity(category))
        );
    }

    @Override
    @Transactional
    public boolean delete(TenantId tenantId, CategoryId categoryId) {
        return jpaRepository.deleteByTenantIdAndId(tenantId.value(), categoryId.value()) > 0;
    }
}
