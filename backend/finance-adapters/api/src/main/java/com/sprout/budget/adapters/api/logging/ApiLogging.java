package com.sprout.budget.adapters.api.logging;

import org.slf4j.MDC;

import java.util.UUID;

/**
 * Shared constants and helpers for API request correlation in logs.
 */
public final class ApiLogging {

    public static final String REQUEST_ID_HEADER = "X-Request-Id";
    public static final String MDC_REQUEST_ID = "requestId";
    public static final String MDC_TENANT_ID = "tenantId";
    public static final String MDC_HTTP_METHOD = "httpMethod";
    public static final String MDC_HTTP_PATH = "httpPath";

    private ApiLogging() {
    }

    public static String resolveRequestId(String headerValue) {
        if (headerValue != null && !headerValue.isBlank()) {
            return headerValue.trim();
        }
        return UUID.randomUUID().toString();
    }

    public static void putRequestContext(String requestId, String method, String path) {
        MDC.put(MDC_REQUEST_ID, requestId);
        MDC.put(MDC_HTTP_METHOD, method);
        MDC.put(MDC_HTTP_PATH, path);
    }

    public static void putTenantId(String tenantId) {
        MDC.put(MDC_TENANT_ID, tenantId);
    }

    public static void clearRequestContext() {
        MDC.remove(MDC_REQUEST_ID);
        MDC.remove(MDC_TENANT_ID);
        MDC.remove(MDC_HTTP_METHOD);
        MDC.remove(MDC_HTTP_PATH);
    }
}
