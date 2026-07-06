package com.sprout.budget.adapters.integration.parsers.wallet;

import com.sprout.budget.application.port.WalletNoteParserPort;
import com.sprout.budget.application.wallet.ParsedWalletNote;
import com.sprout.budget.application.wallet.WalletNoteBatchParseResult;
import org.springframework.stereotype.Component;
import java.util.Optional;

@Component
public class WalletNoteParserAdapter implements WalletNoteParserPort {

    private final WalletNotesParser parser = new WalletNotesParser();

    @Override
    public Optional<ParsedWalletNote> parseSingle(String content) {
        return Optional.ofNullable(parser.parseSingle(content));
    }

    @Override
    public Optional<ParsedWalletNote> buildFromFields(
            String name,
            String merchant,
            String amount,
            String date,
            String location
    ) {
        return Optional.ofNullable(parser.buildFromFields(name, merchant, amount, date, location));
    }

    @Override
    public WalletNoteBatchParseResult parseBatch(String content) {
        return parser.parse(content);
    }
}
