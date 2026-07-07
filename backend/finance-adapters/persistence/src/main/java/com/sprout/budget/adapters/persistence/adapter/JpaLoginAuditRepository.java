package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.LoginAuditEntity;
import com.sprout.budget.adapters.persistence.jpa.LoginAuditJpaRepository;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.LoginAuditRepository;
import java.time.Instant;
import java.util.UUID;
import org.springframework.stereotype.Repository;

@Repository
public class JpaLoginAuditRepository implements LoginAuditRepository {

    private final LoginAuditJpaRepository jpaRepository;

    public JpaLoginAuditRepository(LoginAuditJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public void record(
            UserId userId,
            String email,
            String eventType,
            String ipAddress,
            String userAgent,
            boolean success
    ) {
        LoginAuditEntity entity = new LoginAuditEntity();
        entity.setId(UUID.randomUUID());
        entity.setUserId(userId == null ? null : userId.value());
        entity.setEmail(email);
        entity.setEventType(eventType);
        entity.setIpAddress(ipAddress);
        entity.setUserAgent(userAgent);
        entity.setSuccess(success);
        entity.setCreatedAt(Instant.now());
        jpaRepository.save(entity);
    }
}
