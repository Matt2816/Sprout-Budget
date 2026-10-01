package com.sprout.budget.adapters.persistence.tenant;

import com.sprout.budget.domain.tenant.TenantId;

import java.util.Optional;
import java.util.function.Supplier;

/**
 * Thread-local tenant override for background jobs that have no JWT.
 * Checked by {@link SecurityAwareTenantContext} before falling back to auth.
 */
public final class TenantScope {

    private static final ThreadLocal<TenantId> CURRENT = new ThreadLocal<>();

    private TenantScope() {}

    public static Optional<TenantId> current() {
        return Optional.ofNullable(CURRENT.get());
    }

    public static <T> T call(TenantId tenantId, Supplier<T> action) {
        if (tenantId == null) {
            throw new IllegalArgumentException("tenantId is required");
        }
        TenantId previous = CURRENT.get();
        CURRENT.set(tenantId);
        try {
            return action.get();
        } finally {
            if (previous == null) {
                CURRENT.remove();
            } else {
                CURRENT.set(previous);
            }
        }
    }

    public static void run(TenantId tenantId, Runnable action) {
        call(tenantId, () -> {
            action.run();
            return null;
        });
    }
}
