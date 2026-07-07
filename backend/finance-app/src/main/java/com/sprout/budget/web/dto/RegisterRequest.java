package com.sprout.budget.web.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record RegisterRequest(
        @NotBlank @Email String email,
        @NotBlank String password,
        String displayName,
        String setupToken,
        String deviceInfo
) {
}
