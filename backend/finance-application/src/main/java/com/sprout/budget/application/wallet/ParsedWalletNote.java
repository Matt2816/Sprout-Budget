package com.sprout.budget.application.wallet;

import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.Money;

import java.time.LocalDate;

public record ParsedWalletNote(
        String description,
        String rawMerchant,
        Money amount,
        LocalDate transactionDate,
        String location,
        String cardType,
        DedupeFingerprint walletLegacyFingerprint
) {}
