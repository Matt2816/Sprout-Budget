package com.sprout.budget.application.port;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.result.BulkImportResult;
import java.util.List;

public interface BulkImportPort {

    BulkImportResult importBatch(List<IngestTransactionCommand> commands);
}
