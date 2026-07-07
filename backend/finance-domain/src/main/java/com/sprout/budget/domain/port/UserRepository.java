package com.sprout.budget.domain.port;

import com.sprout.budget.domain.auth.User;
import com.sprout.budget.domain.auth.UserId;
import java.util.Optional;

public interface UserRepository {

    User save(User user);

    Optional<User> findById(UserId id);

    Optional<User> findByEmail(String email);

    boolean existsAny();
}
