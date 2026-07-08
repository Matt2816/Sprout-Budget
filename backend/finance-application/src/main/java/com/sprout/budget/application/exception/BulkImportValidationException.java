package com.sprout.budget.application.exception;

import com.sprout.budget.application.result.BulkImportErrorItem;
import java.util.List;

public class BulkImportValidationException extends RuntimeException {

    private final List<BulkImportErrorItem> errors;

    public BulkImportValidationException(List<BulkImportErrorItem> errors) {
        super("Bulk import validation failed");
        this.errors = List.copyOf(errors);
    }

    public List<BulkImportErrorItem> errors() {
        return errors;
    }
}
