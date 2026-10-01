package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.CreateTransactionCommand;
import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.result.IngestTransactionResult;

public class CreateTransactionUseCase {

    private final IngestTransactionsUseCase ingestTransactionsUseCase;
    private final CurrencyResolver currencyResolver;

    public CreateTransactionUseCase(
            IngestTransactionsUseCase ingestTransactionsUseCase,
            CurrencyResolver currencyResolver
    ) {
        this.ingestTransactionsUseCase = ingestTransactionsUseCase;
        this.currencyResolver = currencyResolver;
    }

    public IngestTransactionResult create(CreateTransactionCommand command) {
        return ingestTransactionsUseCase.ingest(toIngestCommand(command, currencyResolver));
    }

    static IngestTransactionCommand toIngestCommand(
            CreateTransactionCommand command,
            CurrencyResolver currencyResolver
    ) {
        return new IngestTransactionCommand(
                command.merchant(),
                command.amount(),
                currencyResolver.resolve(command.currency()),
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
    }
}
