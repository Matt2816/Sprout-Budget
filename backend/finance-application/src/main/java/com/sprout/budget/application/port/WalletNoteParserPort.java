package com.sprout.budget.application.port;

import com.sprout.budget.application.wallet.ParsedWalletNote;
import com.sprout.budget.application.wallet.WalletNoteBatchParseResult;

import java.util.Optional;

public interface WalletNoteParserPort {

    Optional<ParsedWalletNote> parseSingle(String content);

    Optional<ParsedWalletNote> buildFromFields(
            String name,
            String merchant,
            String amount,
            String date,
            String location
    );

    WalletNoteBatchParseResult parseBatch(String content);
}
