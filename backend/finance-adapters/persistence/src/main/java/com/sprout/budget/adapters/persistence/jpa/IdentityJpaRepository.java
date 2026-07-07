package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.IdentityEntity;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface IdentityJpaRepository extends JpaRepository<IdentityEntity, UUID> {

    @Query(value = """
            SELECT i.* FROM identities i
            JOIN users u ON i.user_id = u.id
            WHERE i.provider = 'LOCAL' AND u.email = CAST(:email AS citext)
            """, nativeQuery = true)
    Optional<IdentityEntity> findLocalByEmail(@Param("email") String email);

    Optional<IdentityEntity> findByProviderAndProviderSubject(String provider, String providerSubject);

    Optional<IdentityEntity> findByUserIdAndProvider(UUID userId, String provider);
}
