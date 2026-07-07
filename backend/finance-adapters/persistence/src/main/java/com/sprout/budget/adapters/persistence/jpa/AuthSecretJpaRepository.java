package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.AuthSecretEntity;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AuthSecretJpaRepository extends JpaRepository<AuthSecretEntity, String> {
}
