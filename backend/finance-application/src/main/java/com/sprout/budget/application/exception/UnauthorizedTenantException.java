package com.sprout.budget.application.exception;

/**
 * Raised when a tenant cannot be resolved for an authenticated request.
 */
public class UnauthorizedTenantException extends RuntimeException {

    public UnauthorizedTenantException() {
        super("Tenant context required");
    }
}
