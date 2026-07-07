package com.sprout.budget.domain.port;

import com.sprout.budget.domain.auth.Identity;
import com.sprout.budget.domain.auth.IdentityProvider;
import com.sprout.budget.domain.auth.UserId;
import java.util.Optional;

public interface IdentityRepository {

    Identity save(Identity identity);

    Optional<Identity> findLocalByEmail(String email);

    Optional<Identity> findByProviderAndSubject(IdentityProvider provider, String providerSubject);

    Optional<Identity> findLocalByUserId(UserId userId);
}
