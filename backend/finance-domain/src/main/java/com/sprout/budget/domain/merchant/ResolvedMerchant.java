package com.sprout.budget.domain.merchant;

import com.sprout.budget.domain.category.CategoryId;

import java.util.Optional;
import java.util.UUID;

public record ResolvedMerchant(
        UUID merchantId,
        String canonicalName,
        String categorySlug,
        double confidence,
        ResolutionTier tier
) {
    public Optional<CategoryId> categoryId() {
        return Optional.empty();
    }
}
