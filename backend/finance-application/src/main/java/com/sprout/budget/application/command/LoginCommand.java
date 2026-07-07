package com.sprout.budget.application.command;

public record LoginCommand(
        String email,
        String password,
        String deviceInfo,
        String ipAddress,
        String userAgent
) {
}
