package com.sprout.budget.application.wallet;

import java.util.List;

public record WalletNoteBatchParseResult(
        List<ParsedWalletNote> notes,
        int skippedBlocks
) {}
