package com.sprout.budget.domain.transaction;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.time.format.DateTimeParseException;
import java.util.List;
import java.util.Locale;

/**
 * Shared transaction field parsing — ported from Finance-Manager {@code TransactionFieldParser}.
 */
public final class TransactionDateParser {

    public static final String DEFAULT_CURRENCY = "CAD";

    private static final DateTimeFormatter WALLET_DATE = DateTimeFormatter.ofPattern(
            "MMMM d, yyyy 'at' h:mm:ss a",
            Locale.ENGLISH
    );

    private static final DateTimeFormatter EXCEL_DATE_NO_PERIOD = DateTimeFormatter.ofPattern(
            "d MMM yyyy",
            Locale.ENGLISH
    );

    private static final DateTimeFormatter EXCEL_DATE_WITH_PERIOD = DateTimeFormatter.ofPattern(
            "d MMM. yyyy",
            Locale.ENGLISH
    );

    private static final DateTimeFormatter EXCEL_DATE_MONTH_ONLY_PERIOD = DateTimeFormatter.ofPattern(
            "MMM. yyyy",
            Locale.ENGLISH
    );

    private TransactionDateParser() {}

    public static String normalizeAmountString(String rawAmount) {
        if (rawAmount == null || rawAmount.isBlank()) {
            return null;
        }
        String amount = rawAmount.trim().replace("$", "").replace(",", "");
        if (amount.isEmpty() || !amount.matches("-?\\d+(\\.\\d+)?")) {
            return null;
        }
        return amount;
    }

    public static BigDecimal parseAmountValue(String rawAmount) {
        String normalized = normalizeAmountString(rawAmount);
        if (normalized == null) {
            return null;
        }
        return new BigDecimal(normalized);
    }

    public static LocalDate parseOccurredOn(String rawDate) {
        if (rawDate == null || rawDate.isBlank()) {
            return null;
        }

        String dateText = normalizeLine(rawDate);
        for (String zone : List.of(" EDT", " EST", " PST", " PDT", " CDT", " CST", " MDT", " MST")) {
            if (dateText.endsWith(zone)) {
                dateText = dateText.substring(0, dateText.length() - zone.length()).trim();
                break;
            }
        }

        try {
            LocalDateTime dateTime = LocalDateTime.parse(dateText, WALLET_DATE);
            return dateTime.toLocalDate();
        } catch (DateTimeParseException ex) {
            try {
                return LocalDate.parse(dateText, DateTimeFormatter.ISO_LOCAL_DATE);
            } catch (DateTimeParseException ignored) {
                try {
                    return LocalDate.parse(dateText, EXCEL_DATE_NO_PERIOD);
                } catch (DateTimeParseException ignored2) {
                    try {
                        return LocalDate.parse(dateText, EXCEL_DATE_WITH_PERIOD);
                    } catch (DateTimeParseException ignored3) {
                        try {
                            return LocalDate.parse(dateText, EXCEL_DATE_MONTH_ONLY_PERIOD);
                        } catch (DateTimeParseException ignored4) {
                            if (dateText.length() >= 10) {
                                try {
                                    return LocalDate.parse(
                                            dateText.substring(0, 10),
                                            DateTimeFormatter.ISO_LOCAL_DATE
                                    );
                                } catch (DateTimeParseException ignored5) {
                                    return null;
                                }
                            }
                            return null;
                        }
                    }
                }
            }
        }
    }

    private static String normalizeLine(String line) {
        return line.replace('\u202f', ' ').trim();
    }
}
