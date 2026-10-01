package com.sprout.budget.adapters.integration.parsers.wallet;

import com.sprout.budget.application.wallet.ParsedWalletNote;
import com.sprout.budget.application.wallet.WalletNoteBatchParseResult;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.TransactionDateParser;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Apple Wallet note parser — ported from Finance-Manager {@code WalletNotesParser}.
 */
public final class WalletNotesParser {

    private static final Pattern FIELD_LINE = Pattern.compile(
            "^(Name|Merchant|Amount|Date|Location):\\s*(.*)$"
    );

    public WalletNoteBatchParseResult parse(String content) {
        List<ParsedWalletNote> notes = new ArrayList<>();
        int skippedBlocks = 0;

        for (String block : content.split("-{28,}")) {
            if (block.isBlank()) {
                continue;
            }
            ParsedWalletNote note = parseBlock(block);
            if (note != null) {
                notes.add(note);
            } else if (block.contains("Amount:")) {
                skippedBlocks++;
            }
        }

        return new WalletNoteBatchParseResult(notes, skippedBlocks);
    }

    public ParsedWalletNote parseSingle(String content) {
        if (content == null || content.isBlank()) {
            return null;
        }

        String block = content.trim().replaceAll("(?m)^-{28,}\\s*$", "").trim();
        if (block.isBlank()) {
            return null;
        }

        return parseBlock(block);
    }

    public ParsedWalletNote buildFromFields(
            String name,
            String merchant,
            String amount,
            String date,
            String location
    ) {
        String amountStr = TransactionDateParser.normalizeAmountString(amount);
        LocalDate transactionDate = TransactionDateParser.parseOccurredOn(date);
        if (amountStr == null || transactionDate == null) {
            return null;
        }

        String resolvedName = name == null ? "" : name.trim();
        String resolvedMerchant = merchant == null ? "" : merchant.trim();
        if (resolvedMerchant.isEmpty()) {
            resolvedMerchant = resolvedName;
        }
        if (resolvedName.isEmpty()) {
            resolvedName = resolvedMerchant;
        }
        if (resolvedMerchant.isEmpty()) {
            return null;
        }

        String resolvedLocation = location == null ? "" : location.trim();
        String cardType = inferCardType(resolvedName);
        Money money = toWalletExpenseMoney(amountStr);

        DedupeFingerprint walletLegacy = DedupeFingerprint.walletLegacy(
                resolvedName,
                resolvedMerchant,
                amountStr,
                transactionDate,
                resolvedLocation
        );

        return new ParsedWalletNote(
                resolvedName,
                resolvedMerchant,
                money,
                transactionDate,
                resolvedLocation,
                cardType,
                walletLegacy
        );
    }

    private ParsedWalletNote parseBlock(String block) {
        Map<String, String> fields = parseFields(block);
        return buildFromFields(
                fields.getOrDefault("name", ""),
                fields.getOrDefault("merchant", ""),
                fields.get("amount"),
                fields.get("date"),
                fields.getOrDefault("location", "")
        );
    }

    private static Map<String, String> parseFields(String block) {
        LinkedHashMap<String, String> fields = new LinkedHashMap<>();
        String currentKey = null;
        StringBuilder currentValue = new StringBuilder();

        for (String rawLine : block.split("\\R")) {
            String line = normalizeLine(rawLine);
            if (line.isEmpty()) {
                continue;
            }

            Matcher matcher = FIELD_LINE.matcher(line);
            if (matcher.matches()) {
                flushField(fields, currentKey, currentValue);
                currentKey = matcher.group(1).toLowerCase(Locale.ROOT);
                currentValue = new StringBuilder(matcher.group(2).trim());
            } else if (currentKey != null) {
                if (!currentValue.isEmpty()) {
                    currentValue.append('\n');
                }
                currentValue.append(line);
            }
        }

        flushField(fields, currentKey, currentValue);
        return fields;
    }

    private static void flushField(
            Map<String, String> fields,
            String currentKey,
            StringBuilder currentValue
    ) {
        if (currentKey != null) {
            fields.put(currentKey, currentValue.toString().trim());
        }
    }

    private static String normalizeLine(String line) {
        return line.replace('\u202f', ' ').trim();
    }

    /**
     * Apple Wallet reports purchase amounts as positive values. Sprout stores expenses as negative.
     */
    private static Money toWalletExpenseMoney(String amountStr) {
        BigDecimal value = new BigDecimal(amountStr);
        if (value.signum() > 0) {
            value = value.negate();
        }
        return Money.cad(value);
    }

    private static String inferCardType(String name) {
        String lower = name.toLowerCase(Locale.ROOT);
        if (lower.contains("american express") || lower.contains("amex")) {
            return "amex";
        }
        if (lower.contains("visa")) {
            return "visa";
        }
        if (lower.contains("mastercard")) {
            return "mastercard";
        }
        if (lower.contains("debit")) {
            return "debit";
        }
        return "other";
    }
}
