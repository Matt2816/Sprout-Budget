package com.sprout.budget.domain.port;

import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.tenant.TenantId;

import java.util.List;
import java.util.Optional;

public interface CategoryRepository {

    List<Category> findByTenant(TenantId tenantId);

    Optional<Category> findById(TenantId tenantId, CategoryId categoryId);

    Optional<Category> findBySlug(TenantId tenantId, String slug);

    Optional<Category> findByNameIgnoreCase(TenantId tenantId, String name);

    Category save(Category category);

    boolean delete(TenantId tenantId, CategoryId categoryId);
}
