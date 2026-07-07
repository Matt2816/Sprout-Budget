package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.entity.AuthSecretEntity;
import com.sprout.budget.adapters.persistence.jpa.AuthSecretJpaRepository;
import com.sprout.budget.domain.port.AuthSecretRepository;
import java.time.Instant;
import java.util.Optional;
import org.springframework.stereotype.Repository;

@Repository
public class JpaAuthSecretRepository implements AuthSecretRepository {

    private final AuthSecretJpaRepository jpaRepository;

    public JpaAuthSecretRepository(AuthSecretJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Optional<String> findById(String id) {
        return jpaRepository.findById(id).map(AuthSecretEntity::getValue);
    }

    @Override
    public void save(String id, String value) {
        Instant now = Instant.now();
        AuthSecretEntity entity = jpaRepository.findById(id).orElseGet(AuthSecretEntity::new);
        entity.setId(id);
        entity.setValue(value);
        if (entity.getCreatedAt() == null) {
            entity.setCreatedAt(now);
        }
        entity.setUpdatedAt(now);
        jpaRepository.save(entity);
    }
}
