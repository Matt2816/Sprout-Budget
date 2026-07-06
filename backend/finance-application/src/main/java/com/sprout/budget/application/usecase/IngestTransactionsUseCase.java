package com.sprout.budget.application.usecase;

import com.sprout.budget.application.command.IngestTransactionCommand;
import com.sprout.budget.application.command.WalletCaptureCommand;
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
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Optional;

public class IngestTransactionsUseCase {

    private static final Logger log = LoggerFactory.getLogger(IngestTransactionsUseCase.class);

    private final TenantContextPort tenantContext;
    private final TransactionRepository transactionRepository;
    private final MerchantRuleRepository merchantRuleRepository;
    private final CategoryRepository categoryRepository;
    private final MerchantNormalizer merchantNormalizer;
    private final DedupeService dedupeService;
    private final MerchantCategorizationService categorizationService;
    private final WalletNoteParserPort walletNoteParser;

    public IngestTransactionsUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            MerchantRuleRepository merchantRuleRepository,
            CategoryRepository categoryRepository,
            MerchantNormalizer merchantNormalizer,
            DedupeService dedupeService,
            MerchantCategorizationService categorizationService,
            WalletNoteParserPort walletNoteParser
    ) {
        this.tenantContext = tenantContext;
        this.transactionRepository = transactionRepository;
        this.merchantRuleRepository = merchantRuleRepository;
        this.categoryRepository = categoryRepository;
        this.merchantNormalizer = merchantNormalizer;
        this.dedupeService = dedupeService;
        this.categorizationService = categorizationService;
        this.walletNoteParser = walletNoteParser;
    }

    public IngestTransactionResult ingest(IngestTransactionCommand command) {
        TenantId tenantId = tenantContext.currentTenantId();

        if (command.merchant() == null || command.merchant().isBlank()) {
            log.debug("Ingest skipped tenant={} reason=missing merchant", tenantId);
            return IngestTransactionResult.skipped("Merchant is required");
        }
        if (command.amount() == null || command.transactionDate() == null) {
            log.debug("Ingest skipped tenant={} reason=missing amount or date", tenantId);
            return IngestTransactionResult.skipped("Amount and transaction date are required");
        }

        Money money = Money.usd(command.amount());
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

        Optional<Transaction> existing = findExisting(tenantId, fingerprint, command);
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
        CategoryId categoryId = command.explicitCategoryId() != null
                ? command.explicitCategoryId()
                : categorizationService.categorize(merchant, rules).orElse(null);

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
                .confidenceLevel(command.confidenceLevel())
                .dedupeFingerprint(fingerprint)
                .walletLegacyFingerprint(walletLegacy.orElse(null))
                .categoryId(categoryId)
                .externalId(command.externalId())
                .location(command.location())
                .cardType(command.cardType())
                .createdAt(Instant.now())
                .updatedAt(Instant.now())
                .build();

        if (command.externalId() != null && !command.externalId().isBlank()) {
            DedupeFingerprint externalFp = DedupeFingerprint.external(command.externalId());
            Optional<Transaction> externalDuplicate =
                    transactionRepository.findByDedupeFingerprint(tenantId, externalFp);
            if (externalDuplicate.isPresent()) {
                log.info(
                        "Ingest duplicate by externalId tenant={} externalId={} existingTransactionId={}",
                        tenantId,
                        command.externalId(),
                        externalDuplicate.get().id().value()
                );
                return IngestTransactionResult.duplicate(externalDuplicate.get());
            }
        }

        Transaction saved = transactionRepository.save(transaction);

        if (command.confidenceLevel() == ConfidenceLevel.LOW_REVIEW) {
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
            IngestTransactionCommand command
    ) {
        Optional<Transaction> byStandard = transactionRepository.findByDedupeFingerprint(tenantId, fingerprint);
        if (byStandard.isPresent()) {
            return byStandard;
        }

        return dedupeService.walletLegacyFingerprint(
                command.description(),
                command.merchant(),
                Money.usd(command.amount()),
                command.transactionDate(),
                command.location()
        ).flatMap(walletFp -> transactionRepository.findByWalletLegacyFingerprint(tenantId, walletFp));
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
