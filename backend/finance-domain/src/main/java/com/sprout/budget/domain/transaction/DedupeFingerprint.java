package com.sprout.budget.domain.transaction;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDate;
import java.util.HexFormat;
import java.util.Objects;

public record DedupeFingerprint(String value) {

    public DedupeFingerprint {
        Objects.requireNonNull(value, "value");
        if (value.isBlank()) {
            throw new IllegalArgumentException("Dedupe fingerprint cannot be blank");
        }
    }

    /**
     * Primary cross-source fingerprint: normalized merchant + amount + date + currency.
     */
    public static DedupeFingerprint standard(
            MerchantName merchant,
            Money money,
            LocalDate transactionDate
    ) {
        String payload = String.join(
                "|",
                merchant.normalized(),
                money.fingerprintComponent(),
                transactionDate.toString()
        );
        return new DedupeFingerprint(sha256(payload));
    }

    /**
     * Apple Wallet note fingerprint (ported from Finance-Manager {@code hashTransaction}).
     */
    public static DedupeFingerprint walletLegacy(
            String name,
            String merchant,
            String amount,
            LocalDate transactionDate,
            String location
    ) {
        String payload = String.join(
                "|",
                nullToEmpty(name),
                nullToEmpty(merchant),
                nullToEmpty(amount),
                transactionDate.toString(),
                nullToEmpty(location)
        );
        return new DedupeFingerprint(sha256(payload));
    }

    /**
     * Legacy fingerprint namespace for FITID-only storage. Prefer storing the
     * content fingerprint on {@code dedupe_fingerprint} and the raw FITID on
     * {@code external_id}; kept for callers that still synthesize {@code ext:} keys.
     */
    public static DedupeFingerprint external(String externalId) {
        return new DedupeFingerprint("ext:" + sha256(externalId));
    }

    private static String nullToEmpty(String value) {
        return value == null ? "" : value;
    }

    private static String sha256(String payload) {
        try {
            MessageDigest digest = MessageDigest.getInstance("SHA-256");
            byte[] hash = digest.digest(payload.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException ex) {
            throw new IllegalStateException("SHA-256 not available", ex);
        }
    }
}
