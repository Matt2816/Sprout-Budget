package com.sprout.budget.application.command;

public record RegisterUserCommand(
        String email,
        String password,
        String displayName,
        String setupToken,
        String deviceInfo,
        String ipAddress,
        String userAgent
) {
}
