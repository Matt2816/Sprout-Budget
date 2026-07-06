package com.sprout.budget.adapters.api.logging;

import com.sprout.budget.application.port.TenantContextPort;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;
import org.springframework.web.util.ContentCachingRequestWrapper;
import org.springframework.web.util.ContentCachingResponseWrapper;
import java.io.IOException;
import java.util.Set;

@Component
@Order(Ordered.HIGHEST_PRECEDENCE)
public class RequestLoggingFilter extends OncePerRequestFilter {

    private static final Logger log = LoggerFactory.getLogger(RequestLoggingFilter.class);

    private static final Set<String> QUIET_PATH_PREFIXES = Set.of(
            "/actuator",
            "/swagger-ui",
            "/v3/api-docs"
    );

    private final TenantContextPort tenantContext;

    public RequestLoggingFilter(TenantContextPort tenantContext) {
        this.tenantContext = tenantContext;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        String path = request.getRequestURI();
        return QUIET_PATH_PREFIXES.stream().anyMatch(path::startsWith);
    }

    @Override
    protected void doFilterInternal(
            HttpServletRequest request,
            HttpServletResponse response,
            FilterChain filterChain
    ) throws ServletException, IOException {
        long startNanos = System.nanoTime();
        String requestId = ApiLogging.resolveRequestId(request.getHeader(ApiLogging.REQUEST_ID_HEADER));
        String method = request.getMethod();
        String path = request.getRequestURI();
        String query = request.getQueryString();

        ApiLogging.putRequestContext(requestId, method, path);
        ApiLogging.putTenantId(tenantContext.currentTenantId().value().toString());
        response.setHeader(ApiLogging.REQUEST_ID_HEADER, requestId);

        ContentCachingRequestWrapper wrappedRequest = new ContentCachingRequestWrapper(request);
        ContentCachingResponseWrapper wrappedResponse = new ContentCachingResponseWrapper(response);

        log.info(
                "API request started method={} path={}{} remoteAddr={} userAgent={}",
                method,
                path,
                query == null ? "" : "?" + query,
                request.getRemoteAddr(),
                nullToDash(request.getHeader("User-Agent"))
        );

        try {
            filterChain.doFilter(wrappedRequest, wrappedResponse);
        } finally {
            long durationMs = (System.nanoTime() - startNanos) / 1_000_000;
            int status = wrappedResponse.getStatus();

            if (status >= 500) {
                log.error(
                        "API request failed method={} path={} status={} durationMs={}",
                        method,
                        path,
                        status,
                        durationMs
                );
            } else if (status >= 400) {
                log.warn(
                        "API request client error method={} path={} status={} durationMs={}",
                        method,
                        path,
                        status,
                        durationMs
                );
            } else {
                log.info(
                        "API request completed method={} path={} status={} durationMs={}",
                        method,
                        path,
                        status,
                        durationMs
                );
            }

            wrappedResponse.copyBodyToResponse();
            ApiLogging.clearRequestContext();
        }
    }

    private static String nullToDash(String value) {
        return value == null || value.isBlank() ? "-" : value;
    }
}
