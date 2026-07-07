package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.OAuthStateEntity;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface OAuthStateJpaRepository extends JpaRepository<OAuthStateEntity, UUID> {

    Optional<OAuthStateEntity> findByStateHashAndConsumedAtIsNull(String stateHash);
}
