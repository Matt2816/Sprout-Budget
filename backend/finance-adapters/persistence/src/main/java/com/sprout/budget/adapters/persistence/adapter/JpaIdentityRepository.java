package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.IdentityJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.AuthPersistenceMapper;
import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.auth.IdentityProvider;
import com.sprout.budget.domain.auth.UserId;
import com.sprout.budget.domain.port.IdentityRepository;
import java.util.Optional;
import org.springframework.stereotype.Repository;

@Repository
public class JpaIdentityRepository implements IdentityRepository {

    private final IdentityJpaRepository jpaRepository;

    public JpaIdentityRepository(IdentityJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Identity save(Identity identity) {
        return AuthPersistenceMapper.toDomain(jpaRepository.save(AuthPersistenceMapper.toEntity(identity)));
    }

    @Override
    public Optional<Identity> findLocalByEmail(String email) {
        return jpaRepository.findLocalByEmail(email).map(AuthPersistenceMapper::toDomain);
    }

    @Override
    public Optional<Identity> findByProviderAndSubject(IdentityProvider provider, String providerSubject) {
        return jpaRepository.findByProviderAndProviderSubject(provider.name(), providerSubject)
                .map(AuthPersistenceMapper::toDomain);
    }

    @Override
    public Optional<Identity> findLocalByUserId(UserId userId) {
        return jpaRepository.findByUserIdAndProvider(userId.value(), IdentityProvider.LOCAL.name())
                .map(AuthPersistenceMapper::toDomain);
    }
}
