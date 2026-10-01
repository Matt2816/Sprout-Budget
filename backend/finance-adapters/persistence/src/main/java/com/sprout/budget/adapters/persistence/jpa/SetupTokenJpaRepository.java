package com.sprout.budget.adapters.persistence.jpa;

import com.sprout.budget.adapters.persistence.entity.SetupTokenEntity;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface SetupTokenJpaRepository extends JpaRepository<SetupTokenEntity, UUID> {

    @Query("SELECT COUNT(s) > 0 FROM SetupTokenEntity s WHERE s.usedAt IS NULL AND s.expiresAt > CURRENT_TIMESTAMP")
    boolean hasUnusedToken();

    Optional<SetupTokenEntity> findByTokenHashAndUsedAtIsNull(String tokenHash);

    @Modifying
    @Query(value = """
            UPDATE setup_tokens
            SET used_at = :now
            WHERE token_hash = :tokenHash
              AND used_at IS NULL
              AND expires_at > :now
            """, nativeQuery = true)
    int consumeUnusedToken(@Param("tokenHash") String tokenHash, @Param("now") Instant now);
}
