package com.sprout.budget.domain.service;

import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionSource;

import java.time.LocalDate;
import java.util.Optional;

public final class DedupeService {

    private final MerchantNormalizer merchantNormalizer;

    public DedupeService(MerchantNormalizer merchantNormalizer) {
        this.merchantNormalizer = merchantNormalizer;
    }

    public DedupeFingerprint computeFingerprint(
            String rawMerchant,
            Money amount,
            LocalDate transactionDate,
            TransactionSource source,
            String description,
            String location
    ) {
        String normalized = merchantNormalizer.normalize(rawMerchant);
        MerchantName merchant = MerchantName.of(rawMerchant, normalized);
        return DedupeFingerprint.standard(merchant, amount, transactionDate);
    }

    public Optional<DedupeFingerprint> walletLegacyFingerprint(
            String description,
            String rawMerchant,
            Money amount,
            LocalDate transactionDate,
            String location
    ) {
        if (description == null && rawMerchant == null) {
            return Optional.empty();
        }
        String name = description == null ? "" : description;
        String merchant = rawMerchant == null ? name : rawMerchant;
        return Optional.of(DedupeFingerprint.walletLegacy(
                name,
                merchant,
                amount.abs().amount().stripTrailingZeros().toPlainString(),
                transactionDate,
                location == null ? "" : location
        ));
    }

    public boolean isDuplicate(Transaction existing, Transaction incoming) {
        if (existing.dedupeFingerprint().value().equals(incoming.dedupeFingerprint().value())) {
            return true;
        }
        return incoming.walletLegacyFingerprint()
                .flatMap(incomingWallet -> existing.walletLegacyFingerprint()
                        .map(existingWallet -> existingWallet.value().equals(incomingWallet.value())))
                .orElse(false);
    }

    /**
     * Content-fingerprint match policy for cross-source dedupe.
     * <p>
     * If either side lacks an external id (FITID), treat as a duplicate.
     * If both have external ids and they differ, keep both (two distinct bank lines).
     */
    public boolean isContentDuplicate(Optional<String> existingExternalId, String incomingExternalId) {
        boolean incomingBlank = incomingExternalId == null || incomingExternalId.isBlank();
        boolean existingBlank = existingExternalId.isEmpty()
                || existingExternalId.get() == null
                || existingExternalId.get().isBlank();
        if (incomingBlank || existingBlank) {
            return true;
        }
        return existingExternalId.get().equals(incomingExternalId);
    }
}
