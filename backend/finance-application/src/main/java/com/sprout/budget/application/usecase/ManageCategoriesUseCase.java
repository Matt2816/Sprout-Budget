package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.CreateCategoryCommand;
import com.sprout.budget.application.command.UpdateCategoryCommand;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.tenant.TenantId;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.Optional;

public class ManageCategoriesUseCase {

    private static final Logger log = LoggerFactory.getLogger(ManageCategoriesUseCase.class);

    private final TenantContextPort tenantContext;
    private final CategoryRepository categoryRepository;
    private final TransactionRepository transactionRepository;

    public ManageCategoriesUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository
    ) {
        this.tenantContext = tenantContext;
        this.categoryRepository = categoryRepository;
        this.transactionRepository = transactionRepository;
    }

    public List<Category> list() {
        return categoryRepository.findByTenant(tenantContext.currentTenantId());
    }

    public Optional<Category> get(String categoryId) {
        return categoryRepository.findById(
                tenantContext.currentTenantId(),
                CategoryId.parse(categoryId)
        );
    }

    public Category create(CreateCategoryCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();
        String slug = resolveSlug(command.slug(), command.name());

        if (categoryRepository.findBySlug(tenantId, slug).isPresent()) {
            throw new IllegalArgumentException("Category slug already exists: " + slug);
        }
        if (categoryRepository.findByNameIgnoreCase(tenantId, command.name()).isPresent()) {
            throw new IllegalArgumentException("Category name already exists: " + command.name());
        }

        Category category = new Category(
                CategoryId.generate(),
                tenantId,
                slug,
                command.name().trim(),
                command.icon(),
                command.color(),
                command.sortOrder(),
                false,
                command.monthlyBudget(),
                Instant.now()
        );
        Category saved = categoryRepository.save(category);
        log.info("Category created tenant={} categoryId={} slug={}", tenantId, saved.id().value(), slug);
        return saved;
    }

    public Optional<Category> update(String categoryId, UpdateCategoryCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();
        CategoryId id = CategoryId.parse(categoryId);
        Optional<Category> existingOpt = categoryRepository.findById(tenantId, id);
        if (existingOpt.isEmpty()) {
            return Optional.empty();
        }

        Category existing = existingOpt.get();
        Category updated = existing;

        if (command.name() != null && !command.name().isBlank()) {
            updated = updated.withName(command.name().trim());
        }
        if (command.slug() != null && !command.slug().isBlank()) {
            String slug = resolveSlug(command.slug(), updated.name());
            if (categoryRepository.findBySlug(tenantId, slug)
                    .filter(c -> !c.id().equals(id))
                    .isPresent()) {
                throw new IllegalArgumentException("Category slug already exists: " + slug);
            }
            updated = updated.withSlug(slug);
        }
        if (command.icon() != null) {
            updated = updated.withIcon(command.icon());
        }
        if (command.color() != null) {
            updated = updated.withColor(command.color());
        }
        if (command.sortOrder() != null) {
            updated = updated.withSortOrder(command.sortOrder());
        }
        if (command.monthlyBudget() != null) {
            updated = updated.withMonthlyBudget(command.monthlyBudget());
        }

        Category saved = categoryRepository.save(updated);
        log.info("Category updated tenant={} categoryId={}", tenantId, id.value());
        return Optional.of(saved);
    }

    public boolean delete(String categoryId) {
        TenantId tenantId = tenantContext.currentTenantId();
        CategoryId id = CategoryId.parse(categoryId);
        Optional<Category> existing = categoryRepository.findById(tenantId, id);
        if (existing.isEmpty()) {
            return false;
        }
        if (existing.get().system()) {
            throw new IllegalArgumentException("Cannot delete a system category");
        }
        if (transactionRepository.countByCategory(tenantId, id) > 0) {
            throw new IllegalArgumentException("Cannot delete category that is assigned to transactions");
        }
        boolean deleted = categoryRepository.delete(tenantId, id);
        if (deleted) {
            log.info("Category deleted tenant={} categoryId={}", tenantId, id.value());
        }
        return deleted;
    }

    private static String resolveSlug(String slug, String name) {
        if (slug != null && !slug.isBlank()) {
            return slug.trim().toLowerCase(Locale.ROOT).replace(' ', '-');
        }
        return name.trim().toLowerCase(Locale.ROOT).replace(' ', '-');
    }
}
