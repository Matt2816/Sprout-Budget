package com.sprout.budget.adapters.integration.parsers.wallet;

import com.sprout.budget.application.wallet.ParsedWalletNote;
import org.junit.jupiter.api.Test;
import java.time.LocalDate;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertNull;

class WalletNotesParserTest {

    private final WalletNotesParser parser = new WalletNotesParser();

    @Test
    void parsesSingleWalletNote() {
        String note = """
                Name: American Express
                Merchant: Wendys 6758
                Amount: $12.34
                Date: January 15, 2026 at 3:45:12 PM EST
                Location: 123 Main St
                """;

        ParsedWalletNote parsed = parser.parseSingle(note);

        assertNotNull(parsed);
        assertEquals("Wendys 6758", parsed.rawMerchant());
        assertEquals("-12.34", parsed.amount().amount().toPlainString());
        assertEquals(LocalDate.of(2026, 1, 15), parsed.transactionDate());
        assertEquals("amex", parsed.cardType());
        assertNotNull(parsed.walletLegacyFingerprint());
    }

    @Test
    void skipsInvalidAmount() {
        String note = """
                Name: Test
                Merchant: Test
                Amount: not-a-number
                Date: January 15, 2026 at 3:45:12 PM EST
                """;
        assertNull(parser.parseSingle(note));
    }
}
