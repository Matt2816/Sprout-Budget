package com.sprout.budget.domain.port;

import com.sprout.budget.domain.auth.UserId;

public interface LoginAuditRepository {

    void record(
            UserId userId,
            String email,
            String eventType,
            String ipAddress,
            String userAgent,
            boolean success
    );
}
