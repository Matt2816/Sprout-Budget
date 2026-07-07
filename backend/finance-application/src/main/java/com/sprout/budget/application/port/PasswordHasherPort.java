package com.sprout.budget.application.port;

public interface PasswordHasherPort {

    String hash(String rawPassword);

    boolean matches(String rawPassword, String encodedHash);
}
