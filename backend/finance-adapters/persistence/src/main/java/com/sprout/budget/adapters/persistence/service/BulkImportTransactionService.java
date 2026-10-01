package com.sprout.budget.adapters.persistence.service;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.port.BulkImportPort;
import com.sprout.budget.application.result.BulkImportDuplicateItem;
import com.sprout.budget.application.result.BulkImportResult;
import com.sprout.budget.application.usecase.BulkImportTransactionsUseCase;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import org.springframework.stereotype.Service;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

@Service
public class BulkImportTransactionService implements BulkImportPort {

    static final int CHUNK_SIZE = 500;

    private final BulkImportTransactionsUseCase bulkImportTransactionsUseCase;
    private final TransactionTemplate transactionTemplate;

    public BulkImportTransactionService(
            BulkImportTransactionsUseCase bulkImportTransactionsUseCase,
            PlatformTransactionManager transactionManager
    ) {
        this.bulkImportTransactionsUseCase = bulkImportTransactionsUseCase;
        this.transactionTemplate = new TransactionTemplate(transactionManager);
    }

    @Override
    public BulkImportResult importBatch(List<IngestTransactionCommand> commands) {
        bulkImportTransactionsUseCase.validateBatchSize(commands);

        List<BulkImportDuplicateItem> duplicateItems = new ArrayList<>();
        Set<String> batchFingerprints = new HashSet<>();
        int inserted = 0;
        int duplicates = 0;

        for (int offset = 0; offset < commands.size(); offset += CHUNK_SIZE) {
            int end = Math.min(offset + CHUNK_SIZE, commands.size());
            List<IngestTransactionCommand> chunk = commands.subList(offset, end);
            BulkImportResult chunkResult = transactionTemplate.execute(status ->
                    bulkImportTransactionsUseCase.importChunk(chunk, batchFingerprints)
            );
            if (chunkResult == null) {
                throw new IllegalStateException("Bulk import chunk failed");
            }
            inserted += chunkResult.insertedCount();
            duplicates += chunkResult.skippedDuplicateCount();
            duplicateItems.addAll(chunkResult.skippedDuplicates());
        }

        return BulkImportResult.success(inserted, duplicates, duplicateItems);
    }
}
