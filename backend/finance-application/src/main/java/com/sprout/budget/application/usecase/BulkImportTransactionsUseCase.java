package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.exception.BulkImportValidationException;
import com.sprout.budget.application.result.BulkImportDuplicateItem;
import com.sprout.budget.application.result.BulkImportErrorItem;
import com.sprout.budget.application.result.BulkImportResult;
import com.sprout.budget.application.result.IngestTransactionResult;
import com.sprout.budget.domain.transaction.TransactionSource;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

public class BulkImportTransactionsUseCase {

    private final IngestTransactionsUseCase ingestTransactionsUseCase;

    public BulkImportTransactionsUseCase(IngestTransactionsUseCase ingestTransactionsUseCase) {
        this.ingestTransactionsUseCase = ingestTransactionsUseCase;
    }

    public BulkImportResult importBatch(List<IngestTransactionCommand> commands) {
        validateBatchSize(commands);

        List<BulkImportErrorItem> validationErrors = validateCommands(commands);
        if (!validationErrors.isEmpty()) {
            throw new BulkImportValidationException(validationErrors);
        }

        Set<String> batchFingerprints = new HashSet<>();
        return importChunk(commands, batchFingerprints);
    }

    public void validateBatchSize(List<IngestTransactionCommand> commands) {
        if (commands.size() > IngestTransactionsUseCase.MAX_BULK_IMPORT_ROWS) {
            throw new BulkImportValidationException(List.of(
                    new BulkImportErrorItem(
                            -1,
                            "Batch exceeds maximum of " + IngestTransactionsUseCase.MAX_BULK_IMPORT_ROWS + " rows"
                    )
            ));
        }
    }

    public BulkImportResult importChunk(List<IngestTransactionCommand> commands, Set<String> batchFingerprints) {
        List<BulkImportErrorItem> validationErrors = validateCommands(commands);
        if (!validationErrors.isEmpty()) {
            throw new BulkImportValidationException(validationErrors);
        }

        int inserted = 0;
        int duplicates = 0;
        List<BulkImportDuplicateItem> duplicateItems = new ArrayList<>();

        for (int index = 0; index < commands.size(); index++) {
            IngestTransactionCommand command = withImportSource(commands.get(index));
            IngestTransactionResult result = ingestTransactionsUseCase.ingestBulkRow(command, batchFingerprints);

            switch (result.status()) {
                case "created", "review" -> inserted++;
                case "duplicate" -> {
                    duplicates++;
                    String matchedId = result.transaction() == null
                            ? null
                            : result.transaction().id().value().toString();
                    duplicateItems.add(new BulkImportDuplicateItem(index, "duplicate", matchedId));
                }
                default -> throw new IllegalArgumentException(result.message());
            }
        }

        return BulkImportResult.success(inserted, duplicates, duplicateItems);
    }

    private static List<BulkImportErrorItem> validateCommands(List<IngestTransactionCommand> commands) {
        List<BulkImportErrorItem> errors = new ArrayList<>();
        for (int index = 0; index < commands.size(); index++) {
            IngestTransactionCommand command = commands.get(index);
            if (command.merchant() == null || command.merchant().isBlank()) {
                errors.add(new BulkImportErrorItem(index, "Merchant is required"));
            }
            if (command.amount() == null) {
                errors.add(new BulkImportErrorItem(index, "Amount is required"));
            }
            if (command.transactionDate() == null) {
                errors.add(new BulkImportErrorItem(index, "Transaction date is required"));
            }
        }
        return errors;
    }

    private static IngestTransactionCommand withImportSource(IngestTransactionCommand command) {
        return new IngestTransactionCommand(
                command.merchant(),
                command.amount(),
                command.currency(),
                command.transactionDate(),
                TransactionSource.IMPORT,
                command.confidenceLevel(),
                command.description(),
                command.externalId(),
                command.location(),
                command.cardType(),
                command.accountId(),
                command.explicitCategoryId()
        );
    }
}
