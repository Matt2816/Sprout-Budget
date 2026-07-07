package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.AuthExchangeCodeEntity;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AuthExchangeCodeJpaRepository extends JpaRepository<AuthExchangeCodeEntity, UUID> {

    Optional<AuthExchangeCodeEntity> findByCodeHashAndConsumedAtIsNull(String codeHash);
}
