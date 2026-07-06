package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.CreateTransactionCommand;
import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.result.IngestTransactionResult;

public class CreateTransactionUseCase {

    private final IngestTransactionsUseCase ingestTransactionsUseCase;

    public CreateTransactionUseCase(IngestTransactionsUseCase ingestTransactionsUseCase) {
        this.ingestTransactionsUseCase = ingestTransactionsUseCase;
    }

    public IngestTransactionResult create(CreateTransactionCommand command) {
        IngestTransactionCommand ingestCommand = new IngestTransactionCommand(
                command.merchant(),
                command.amount(),
                command.currency(),
                command.transactionDate(),
                command.source(),
                command.confidenceLevel(),
                command.description(),
                command.externalId(),
                command.location(),
                command.cardType(),
                command.accountId(),
                command.explicitCategoryId()
        );
        return ingestTransactionsUseCase.ingest(ingestCommand);
    }
}
