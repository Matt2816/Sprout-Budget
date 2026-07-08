package com.sprout.budget.application.usecase;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.exception.BulkImportValidationException;
import com.sprout.budget.domain.transaction.TransactionSource;
import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;
import org.junit.jupiter.api.Test;

class BulkImportTransactionsUseCaseTest {

  @Test
  void rejectsBatchLargerThanLimit() {
    var useCase = new BulkImportTransactionsUseCase(null);

    var commands = java.util.stream.IntStream.range(0, 25_001)
        .mapToObj(i -> sampleCommand())
        .toList();

    assertThrows(BulkImportValidationException.class, () -> useCase.importBatch(commands));
  }

  @Test
  void collectsValidationErrorsBeforeIngest() {
    var useCase = new BulkImportTransactionsUseCase(null);

    var ex = assertThrows(
        BulkImportValidationException.class,
        () -> useCase.importBatch(List.of(
                new IngestTransactionCommand(
                        "",
                        BigDecimal.TEN,
                        "USD",
                        LocalDate.now(),
                        TransactionSource.IMPORT,
                        null,
                        null,
                        null,
                        null,
                        null,
                        null
                )
        ))
    );

    assertEquals(1, ex.errors().size());
    assertEquals("Merchant is required", ex.errors().getFirst().reason());
  }

  private static IngestTransactionCommand sampleCommand() {
    return new IngestTransactionCommand(
            "Merchant",
            BigDecimal.TEN,
            "USD",
            LocalDate.now(),
            TransactionSource.IMPORT,
            null,
            null,
            null,
            null,
            null,
            null
    );
  }
}
