package com.sprout.budget.application.usecase;

import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.port.CategoryRepository;

import java.util.List;

public class ListCategoriesUseCase {

    private final TenantContextPort tenantContext;
    private final CategoryRepository categoryRepository;

    public ListCategoriesUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository
    ) {
        this.tenantContext = tenantContext;
        this.categoryRepository = categoryRepository;
    }

    public List<Category> list() {
        return categoryRepository.findByTenant(tenantContext.currentTenantId());
    }
}
