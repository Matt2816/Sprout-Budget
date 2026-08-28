package com.sprout.budget.domain.category;

import com.sprout.budget.domain.tenant.TenantId;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Objects;

public final class Category {

    private final CategoryId id;
    private final TenantId tenantId;
    private final String slug;
    private final String name;
    private final String icon;
    private final String color;
    private final int sortOrder;
    private final boolean system;
    private final BigDecimal monthlyBudget;
    private final Instant createdAt;

    public Category(
            CategoryId id,
            TenantId tenantId,
            String slug,
            String name,
            String icon,
            String color,
            int sortOrder,
            boolean system,
            BigDecimal monthlyBudget,
            Instant createdAt
    ) {
        this.id = Objects.requireNonNull(id);
        this.tenantId = Objects.requireNonNull(tenantId);
        this.slug = Objects.requireNonNull(slug);
        this.name = Objects.requireNonNull(name);
        this.icon = icon;
        this.color = color;
        this.sortOrder = sortOrder;
        this.system = system;
        this.monthlyBudget = monthlyBudget;
        this.createdAt = Objects.requireNonNull(createdAt);
    }

    public CategoryId id() {
        return id;
    }

    public TenantId tenantId() {
        return tenantId;
    }

    public String slug() {
        return slug;
    }

    public String name() {
        return name;
    }

    public String icon() {
        return icon;
    }

    public String color() {
        return color;
    }

    public int sortOrder() {
        return sortOrder;
    }

    public boolean system() {
        return system;
    }

    public BigDecimal monthlyBudget() {
        return monthlyBudget;
    }

    public Instant createdAt() {
        return createdAt;
    }

    public Category withName(String newName) {
        return new Category(id, tenantId, slug, newName, icon, color, sortOrder, system, monthlyBudget, createdAt);
    }

    public Category withSlug(String newSlug) {
        return new Category(id, tenantId, newSlug, name, icon, color, sortOrder, system, monthlyBudget, createdAt);
    }

    public Category withIcon(String newIcon) {
        return new Category(id, tenantId, slug, name, newIcon, color, sortOrder, system, monthlyBudget, createdAt);
    }

    public Category withColor(String newColor) {
        return new Category(id, tenantId, slug, name, icon, newColor, sortOrder, system, monthlyBudget, createdAt);
    }

    public Category withSortOrder(int newSortOrder) {
        return new Category(id, tenantId, slug, name, icon, color, newSortOrder, system, monthlyBudget, createdAt);
    }

    public Category withMonthlyBudget(BigDecimal newMonthlyBudget) {
        return new Category(id, tenantId, slug, name, icon, color, sortOrder, system, newMonthlyBudget, createdAt);
    }
}
