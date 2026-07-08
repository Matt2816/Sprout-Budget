package com.sprout.budget.adapters.persistence.service;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.port.BulkImportPort;
import com.sprout.budget.application.result.BulkImportResult;
import com.sprout.budget.application.usecase.BulkImportTransactionsUseCase;
import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BulkImportTransactionService implements BulkImportPort {

    private final BulkImportTransactionsUseCase bulkImportTransactionsUseCase;

    public BulkImportTransactionService(BulkImportTransactionsUseCase bulkImportTransactionsUseCase) {
        this.bulkImportTransactionsUseCase = bulkImportTransactionsUseCase;
    }

    @Transactional
    public BulkImportResult importBatch(List<IngestTransactionCommand> commands) {
        return bulkImportTransactionsUseCase.importBatch(commands);
    }
}
