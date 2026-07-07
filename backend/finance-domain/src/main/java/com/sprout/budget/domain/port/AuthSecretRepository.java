package com.sprout.budget.domain.port;

import java.util.Optional;

public interface AuthSecretRepository {

    Optional<String> findById(String id);

    void save(String id, String value);
}
