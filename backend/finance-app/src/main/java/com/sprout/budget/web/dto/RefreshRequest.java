package com.sprout.budget.web.dto;

import jakarta.validation.constraints.NotBlank;

public record RefreshRequest(@NotBlank String refreshToken, String deviceInfo) {
}
