package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.sprout.budget.application.command.CreateTransactionCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.TransactionSource;
import java.math.BigDecimal;
import java.time.LocalDate;
import org.junit.jupiter.api.Test;

class CreateTransactionUseCaseTest {

    @Test
    void mapsMissingCurrencyToConfiguredDefault() {
        var resolver = new CurrencyResolver(() -> "CAD");
        var command = new CreateTransactionCommand(
                "Tim Hortons",
                new BigDecimal("-4.25"),
                null,
                LocalDate.of(2026, 8, 27),
                TransactionSource.MANUAL,
                ConfidenceLevel.HIGH,
                null,
                null,
                null,
                null,
                null,
                null
        );

        var ingestCommand = CreateTransactionUseCase.toIngestCommand(command, resolver);

        assertEquals("CAD", ingestCommand.currency());
    }

    @Test
    void normalizesProvidedCurrency() {
        var resolver = new CurrencyResolver(() -> "CAD");
        var command = new CreateTransactionCommand(
                "Tim Hortons",
                new BigDecimal("-4.25"),
                " usd ",
                LocalDate.of(2026, 8, 27),
                TransactionSource.MANUAL,
                ConfidenceLevel.HIGH,
                null,
                null,
                null,
                null,
                null,
                null
        );

        var ingestCommand = CreateTransactionUseCase.toIngestCommand(command, resolver);

        assertEquals("USD", ingestCommand.currency());
    }
}
