package com.sprout.budget.adapters.api.dto;

import com.fasterxml.jackson.annotation.JsonAlias;
import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;

/**
 * Wallet capture payload from the Sprout Budget App Intent or Capture Wallet Transaction automation.
 * Accepts Apple Wallet-style capitalized keys ({@code Merchant}, {@code Amount}, …).
 *
 * <p>{@code category} / {@code categoryId} are optional. When omitted, the server auto-categorizes
 * from merchant/name using normalization + merchant rules (same as Finance Manager).
 */
@JsonIgnoreProperties(ignoreUnknown = true)
public record WalletCaptureRequest(
        @JsonProperty("name") @JsonAlias("Name") String name,
        @JsonProperty("merchant") @JsonAlias("Merchant") String merchant,
        @JsonProperty("amount") @JsonAlias("Amount") @NotBlank String amount,
        @JsonProperty("date") @JsonAlias("Date") @NotBlank String date,
        @JsonProperty("location") @JsonAlias("Location") String location,
        @JsonProperty("categoryId") @JsonAlias("CategoryId") String categoryId,
        @JsonProperty("category") @JsonAlias("Category") String category
) {
    @AssertTrue(message = "merchant or name is required")
    public boolean isMerchantOrNamePresent() {
        boolean hasMerchant = merchant != null && !merchant.isBlank();
        boolean hasName = name != null && !name.isBlank();
        return hasMerchant || hasName;
    }
}
