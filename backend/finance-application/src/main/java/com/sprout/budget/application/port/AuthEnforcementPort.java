package com.sprout.budget.application.port;

/**
 * Whether API authentication is required for finance endpoints.
 */
public interface AuthEnforcementPort {

    boolean isEnforced();
}
