package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.command.WalletCaptureCommand;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.port.WalletNoteParserPort;
import com.sprout.budget.application.result.IngestBatchResult;
import com.sprout.budget.application.result.IngestTransactionResult;
import com.sprout.budget.application.result.WalletCaptureBatchItemResult;
import com.sprout.budget.application.result.WalletCaptureBatchResult;
import com.sprout.budget.application.wallet.ParsedWalletNote;
import com.sprout.budget.application.wallet.WalletNoteBatchParseResult;
import com.sprout.budget.domain.category.Category;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.service.DedupeService;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.service.MerchantNormalizer;
import com.sprout.budget.domain.tenant.TenantId;
import com.sprout.budget.domain.transaction.ConfidenceLevel;
import com.sprout.budget.domain.transaction.DedupeFingerprint;
import com.sprout.budget.domain.transaction.MerchantName;
import com.sprout.budget.domain.transaction.Money;
import com.sprout.budget.domain.transaction.Transaction;
import com.sprout.budget.domain.transaction.TransactionSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Optional;
import java.util.Set;

public class IngestTransactionsUseCase {

    private static final Logger log = LoggerFactory.getLogger(IngestTransactionsUseCase.class);
    static final int MAX_BULK_IMPORT_ROWS = 25_000;

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;
    private final MerchantRuleRepository merchantRuleRepository;
    private final CategoryRepository categoryRepository;
    private final MerchantNormalizer merchantNormalizer;
    private final DedupeService dedupeService;
    private final MerchantCategorizationService categorizationService;
    private final WalletNoteParserPort walletNoteParser;
    private final CurrencyResolver currencyResolver;

    public IngestTransactionsUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            MerchantRuleRepository merchantRuleRepository,
            CategoryRepository categoryRepository,
            MerchantNormalizer merchantNormalizer,
            DedupeService dedupeService,
            MerchantCategorizationService categorizationService,
            WalletNoteParserPort walletNoteParser,
            CurrencyResolver currencyResolver
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
        this.merchantRuleRepository = merchantRuleRepository;
        this.categoryRepository = categoryRepository;
        this.merchantNormalizer = merchantNormalizer;
        this.dedupeService = dedupeService;
        this.categorizationService = categorizationService;
        this.walletNoteParser = walletNoteParser;
        this.currencyResolver = currencyResolver;
    }

    public IngestTransactionResult ingest(IngestTransactionCommand command) {
        return ingestForTenant(tenantContext.currentTenantId(), command);
    }

    public IngestTransactionResult ingestForTenant(TenantId tenantId, IngestTransactionCommand command) {

        if (command.merchant() == null || command.merchant().isBlank()) {
            log.debug("Ingest skipped tenant={} reason=missing merchant", tenantId);
            return IngestTransactionResult.skipped("Merchant is required");
        }
        if (command.amount() == null || command.transactionDate() == null) {
            log.debug("Ingest skipped tenant={} reason=missing amount or date", tenantId);
            return IngestTransactionResult.skipped("Amount and transaction date are required");
        }

        Money money = resolveMoney(command.amount(), command.currency());
        String normalized = merchantNormalizer.normalize(command.merchant());
        MerchantName merchant = MerchantName.of(command.merchant(), normalized);

        DedupeFingerprint fingerprint = dedupeService.computeFingerprint(
                command.merchant(),
                money,
                command.transactionDate(),
                command.source(),
                command.description(),
                command.location()
        );
        DedupeFingerprint storedFingerprint = resolveStoredFingerprint(command, fingerprint);

        Optional<Transaction> existing = findExisting(tenantId, fingerprint, storedFingerprint, command);
        if (existing.isPresent()) {
            log.info(
                    "Ingest duplicate tenant={} merchant={} existingTransactionId={}",
                    tenantId,
                    command.merchant(),
                    existing.get().id().value()
            );
            return IngestTransactionResult.duplicate(existing.get());
        }

        List<MerchantRule> rules = merchantRuleRepository.findActiveForTenant(tenantId);
        CategoryId categoryId;
        if (command.explicitCategoryId() != null) {
            if (categoryRepository.findById(tenantId, command.explicitCategoryId()).isEmpty()) {
                throw new IllegalArgumentException("Category not found");
            }
            categoryId = command.explicitCategoryId();
        } else {
            categoryId = categorizationService.categorize(merchant, rules).orElse(null);
        }

        ConfidenceLevel confidenceLevel = resolveConfidenceLevel(command, categoryId);

        Optional<DedupeFingerprint> walletLegacy = dedupeService.walletLegacyFingerprint(
                command.description(),
                command.merchant(),
                money,
                command.transactionDate(),
                command.location()
        );

        Transaction transaction = Transaction.builder()
                .tenantId(tenantId)
                .accountId(command.accountId())
                .amount(money)
                .description(command.description())
                .merchant(merchant)
                .transactionDate(command.transactionDate())
                .source(command.source())
                .confidenceLevel(confidenceLevel)
                .dedupeFingerprint(storedFingerprint)
                .walletLegacyFingerprint(walletLegacy.orElse(null))
                .categoryId(categoryId)
                .externalId(command.externalId())
                .location(command.location())
                .cardType(command.cardType())
                .createdAt(Instant.now())
                .updatedAt(Instant.now())
                .build();

        Transaction saved = transactionRepository.save(transaction);

        if (confidenceLevel == ConfidenceLevel.LOW_REVIEW) {
            log.info(
                    "Ingest review tenant={} transactionId={} merchant={} source={}",
                    tenantId,
                    saved.id().value(),
                    command.merchant(),
                    command.source()
            );
            return IngestTransactionResult.review(saved);
        }
        log.info(
                "Ingest created tenant={} transactionId={} merchant={} source={} categoryId={}",
                tenantId,
                saved.id().value(),
                command.merchant(),
                command.source(),
                categoryId == null ? "-" : categoryId.value()
        );
        return IngestTransactionResult.created(saved);
    }

    public IngestTransactionResult ingestWalletNote(String content) {
        Optional<ParsedWalletNote> parsed = walletNoteParser.parseSingle(content);
        if (parsed.isEmpty()) {
            log.debug("Wallet note ingest skipped reason=parse failure");
            return IngestTransactionResult.skipped(
                    "Could not parse a transaction (missing or invalid Amount)."
            );
        }

        ParsedWalletNote note = parsed.get();
        IngestTransactionCommand command = new IngestTransactionCommand(
                note.rawMerchant(),
                note.amount().amount(),
                note.amount().currency().getCurrencyCode(),
                note.transactionDate(),
                TransactionSource.WALLET,
                ConfidenceLevel.HIGH,
                note.description(),
                null,
                note.location(),
                note.cardType(),
                null
        );

        TenantId tenantId = tenantContext.currentTenantId();
        Optional<Transaction> legacyDuplicate = transactionRepository
                .findByWalletLegacyFingerprint(tenantId, note.walletLegacyFingerprint());
        if (legacyDuplicate.isPresent()) {
            log.info(
                    "Wallet note duplicate tenant={} existingTransactionId={}",
                    tenantId,
                    legacyDuplicate.get().id().value()
            );
            return IngestTransactionResult.duplicate(legacyDuplicate.get());
        }

        return ingest(command);
    }

    public IngestTransactionResult ingestWalletCapture(WalletCaptureCommand capture) {
        Optional<ParsedWalletNote> parsed = walletNoteParser.buildFromFields(
                capture.name(),
                capture.merchant(),
                capture.amount(),
                capture.date(),
                capture.location()
        );
        if (parsed.isEmpty()) {
            log.debug(
                    "Wallet capture skipped merchant={} reason=invalid amount or date",
                    capture.merchant()
            );
            return IngestTransactionResult.skipped(
                    "Could not build a transaction (missing or invalid amount or date)."
            );
        }

        ParsedWalletNote note = parsed.get();
        CategoryId explicitCategory = resolveExplicitCategory(capture).orElse(null);

        TenantId tenantId = tenantContext.currentTenantId();
        Optional<Transaction> legacyDuplicate = transactionRepository
                .findByWalletLegacyFingerprint(tenantId, note.walletLegacyFingerprint());
        if (legacyDuplicate.isPresent()) {
            log.info(
                    "Wallet capture duplicate tenant={} merchant={} existingTransactionId={}",
                    tenantId,
                    capture.merchant(),
                    legacyDuplicate.get().id().value()
            );
            return IngestTransactionResult.duplicate(legacyDuplicate.get());
        }

        IngestTransactionCommand command = new IngestTransactionCommand(
                note.rawMerchant(),
                note.amount().amount(),
                note.amount().currency().getCurrencyCode(),
                note.transactionDate(),
                TransactionSource.WALLET,
                ConfidenceLevel.HIGH,
                note.description(),
                null,
                note.location(),
                note.cardType(),
                null,
                explicitCategory
        );

        return ingest(command);
    }

    public WalletCaptureBatchResult ingestWalletCaptureBatch(List<WalletCaptureCommand> items) {
        int created = 0;
        int duplicates = 0;
        int skipped = 0;
        List<WalletCaptureBatchItemResult> results = new ArrayList<>();

        for (int i = 0; i < items.size(); i++) {
            IngestTransactionResult result = ingestWalletCapture(items.get(i));
            String transactionId = result.transaction() == null
                    ? null
                    : result.transaction().id().value().toString();

            switch (result.status()) {
                case "created", "review" -> created++;
                case "duplicate" -> duplicates++;
                default -> skipped++;
            }

            results.add(new WalletCaptureBatchItemResult(i, result.status(), result.message(), transactionId));
        }

        return new WalletCaptureBatchResult(items.size(), created, duplicates, skipped, results);
    }

    private Optional<CategoryId> resolveExplicitCategory(WalletCaptureCommand capture) {
        TenantId tenantId = tenantContext.currentTenantId();

        if (capture.categoryId() != null && !capture.categoryId().isBlank()) {
            CategoryId categoryId = CategoryId.parse(capture.categoryId());
            return categoryRepository.findById(tenantId, categoryId).map(Category::id);
        }

        if (capture.categoryName() == null || capture.categoryName().isBlank()) {
            return Optional.empty();
        }

        String trimmed = capture.categoryName().trim();
        String slug = trimmed.toLowerCase(Locale.ROOT).replace(' ', '-');

        Optional<Category> bySlug = categoryRepository.findBySlug(tenantId, slug);
        if (bySlug.isPresent()) {
            return Optional.of(bySlug.get().id());
        }

        return categoryRepository.findByNameIgnoreCase(tenantId, trimmed).map(Category::id);
    }

    public IngestBatchResult ingestWalletNotesBatch(String content) {
        WalletNoteBatchParseResult batch = walletNoteParser.parseBatch(content);
        int imported = 0;
        int skippedDuplicates = 0;

        for (ParsedWalletNote note : batch.notes()) {
            IngestTransactionResult result = ingestWalletNote(formatNote(note));
            switch (result.status()) {
                case "created", "review" -> imported++;
                case "duplicate" -> skippedDuplicates++;
                default -> { }
            }
        }

        return new IngestBatchResult(
                imported,
                batch.skippedBlocks(),
                skippedDuplicates,
                batch.notes().size()
        );
    }

    private Optional<Transaction> findExisting(
            TenantId tenantId,
            DedupeFingerprint fingerprint,
            DedupeFingerprint storedFingerprint,
            IngestTransactionCommand command
    ) {
        if (command.externalId() != null && !command.externalId().isBlank()) {
            Optional<Transaction> byExternal = transactionRepository.findByDedupeFingerprint(
                    tenantId,
                    DedupeFingerprint.external(command.externalId())
            );
            if (byExternal.isPresent()) {
                return byExternal;
            }
            // Imports with an external id (CSV Reference / FITID) dedupe on that id only.
            if (command.source() == TransactionSource.IMPORT) {
                return Optional.empty();
            }
        }

        Optional<Transaction> byStored = transactionRepository.findByDedupeFingerprint(tenantId, storedFingerprint);
        if (byStored.isPresent()) {
            return byStored;
        }

        Optional<Transaction> byStandard = transactionRepository.findByDedupeFingerprint(tenantId, fingerprint);
        if (byStandard.isPresent()) {
            return byStandard;
        }

        return dedupeService.walletLegacyFingerprint(
                command.description(),
                command.merchant(),
                resolveMoney(command.amount(), command.currency()),
                command.transactionDate(),
                command.location()
        ).flatMap(walletFp -> transactionRepository.findByWalletLegacyFingerprint(tenantId, walletFp));
    }

    private Money resolveMoney(BigDecimal amount, String currency) {
        return currencyResolver.toMoney(amount, currency);
    }

    private static DedupeFingerprint resolveStoredFingerprint(
            IngestTransactionCommand command,
            DedupeFingerprint standardFingerprint
    ) {
        if (command.externalId() != null && !command.externalId().isBlank()) {
            return DedupeFingerprint.external(command.externalId());
        }
        return standardFingerprint;
    }

    private static ConfidenceLevel resolveConfidenceLevel(
            IngestTransactionCommand command,
            CategoryId categoryId
    ) {
        if (command.source() == TransactionSource.IMPORT) {
            return categoryId != null ? ConfidenceLevel.HIGH : ConfidenceLevel.LOW_REVIEW;
        }
        return command.confidenceLevel();
    }

    /**
     * Ingest a single row as part of a bulk import batch. Intra-batch duplicates are skipped
     * without aborting the transaction; validation failures throw to roll back the whole batch.
     */
    public IngestTransactionResult ingestBulkRow(
            IngestTransactionCommand command,
            Set<String> batchFingerprints
    ) {
        if (command.merchant() == null || command.merchant().isBlank()) {
            throw new IllegalArgumentException("Merchant is required");
        }
        if (command.amount() == null || command.transactionDate() == null) {
            throw new IllegalArgumentException("Amount and transaction date are required");
        }

        Money money = resolveMoney(command.amount(), command.currency());
        DedupeFingerprint fingerprint = dedupeService.computeFingerprint(
                command.merchant(),
                money,
                command.transactionDate(),
                command.source(),
                command.description(),
                command.location()
        );
        DedupeFingerprint storedFingerprint = resolveStoredFingerprint(command, fingerprint);
        String batchKey = storedFingerprint.value();

        if (batchFingerprints.contains(batchKey)) {
            return IngestTransactionResult.duplicate(null);
        }

        IngestTransactionResult result = ingest(command);
        if ("duplicate".equals(result.status())) {
            return result;
        }
        if ("skipped".equals(result.status())) {
            throw new IllegalArgumentException(result.message());
        }

        batchFingerprints.add(batchKey);
        return result;
    }

    private static String formatNote(ParsedWalletNote note) {
        return """
                Name: %s
                Merchant: %s
                Amount: $%s
                Date: %s
                Location: %s
                """.formatted(
                note.description(),
                note.rawMerchant(),
                note.amount().amount().toPlainString(),
                note.transactionDate(),
                note.location() == null ? "" : note.location()
        ).trim();
    }
}
