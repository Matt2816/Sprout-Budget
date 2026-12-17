package com.sprout.budget.domain.service;

import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.TransactionSource;
import org.junit.jupiter.api.Test;

import java.time.LocalDate;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class DedupeServiceTest {

    private final DedupeService dedupeService =
            new DedupeService(new MerchantNormalizer(MerchantRulePack.loadDefaults()));

    @Test
    void walletLegacyMatchesFinanceManagerFormula() {
        DedupeFingerprint fp = DedupeFingerprint.walletLegacy(
                "American Express",
                "Wendys 6758",
                "12.34",
                LocalDate.of(2026, 1, 15),
                "123 Main St"
        );

        DedupeFingerprint fromService = dedupeService.walletLegacyFingerprint(
                "American Express",
                "Wendys 6758",
                Money.cad("12.34"),
                LocalDate.of(2026, 1, 15),
                "123 Main St"
        ).orElseThrow();

        assertEquals(fp.value(), fromService.value());
    }

    @Test
    void walletLegacyUsesAbsoluteAmountForFingerprint() {
        DedupeFingerprint positive = dedupeService.walletLegacyFingerprint(
                "American Express",
                "Wendys 6758",
                Money.cad("12.34"),
                LocalDate.of(2026, 1, 15),
                "123 Main St"
        ).orElseThrow();

        DedupeFingerprint expense = dedupeService.walletLegacyFingerprint(
                "American Express",
                "Wendys 6758",
                Money.cad("-12.34"),
                LocalDate.of(2026, 1, 15),
                "123 Main St"
        ).orElseThrow();

        assertEquals(positive.value(), expense.value());
    }

    @Test
    void standardFingerprintUsesNormalizedMerchant() {
        DedupeFingerprint a = dedupeService.computeFingerprint(
                "Wendys 6758",
                Money.cad("5.00"),
                LocalDate.of(2026, 1, 1),
                TransactionSource.WALLET,
                null,
                null
        );
        DedupeFingerprint b = dedupeService.computeFingerprint(
                "wendys",
                Money.cad("5.00"),
                LocalDate.of(2026, 1, 1),
                TransactionSource.PLAID,
                null,
                null
        );

        assertEquals(a.value(), b.value());
    }

    @Test
    void differentAmountsProduceDifferentFingerprints() {
        DedupeFingerprint a = dedupeService.computeFingerprint(
                "Starbucks",
                Money.cad("5.00"),
                LocalDate.of(2026, 1, 1),
                TransactionSource.MANUAL,
                null,
                null
        );
        DedupeFingerprint b = dedupeService.computeFingerprint(
                "Starbucks",
                Money.cad("6.00"),
                LocalDate.of(2026, 1, 1),
                TransactionSource.MANUAL,
                null,
                null
        );

        assertNotEquals(a.value(), b.value());
    }

    @Test
    void contentDuplicateWhenEitherSideLacksExternalId() {
        assertTrue(dedupeService.isContentDuplicate(Optional.empty(), "AT1"));
        assertTrue(dedupeService.isContentDuplicate(Optional.of("AT1"), null));
        assertTrue(dedupeService.isContentDuplicate(Optional.of("AT1"), ""));
    }

    @Test
    void contentDuplicateWhenExternalIdsMatch() {
        assertTrue(dedupeService.isContentDuplicate(Optional.of("AT1"), "AT1"));
    }

    @Test
    void contentNotDuplicateWhenExternalIdsDiffer() {
        assertFalse(dedupeService.isContentDuplicate(Optional.of("AT1"), "AT2"));
    }
}
