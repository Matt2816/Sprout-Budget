package com.sprout.budget.adapters.api.controller;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sprout.budget.adapters.api.dto.CreateTransactionRequest;
import com.sprout.budget.adapters.api.dto.IngestTransactionResponse;
import com.sprout.budget.adapters.api.dto.TransactionResponse;
import com.sprout.budget.adapters.api.dto.UpdateTransactionCategoryRequest;
import com.sprout.budget.adapters.api.dto.UpdateTransactionRequest;
import com.sprout.budget.adapters.api.dto.WalletCaptureBatchResponse;
import com.sprout.budget.adapters.api.dto.WalletCaptureRequest;
import com.sprout.budget.adapters.api.dto.WalletCaptureSetupResponse;
import com.sprout.budget.application.command.CreateTransactionCommand;
import com.sprout.budget.application.command.UpdateTransactionCommand;
import com.sprout.budget.application.command.WalletCaptureCommand;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.result.IngestTransactionResult;
import com.sprout.budget.application.result.TransactionPageResult;
import com.sprout.budget.application.usecase.CreateTransactionUseCase;
import com.sprout.budget.application.usecase.DeleteTransactionUseCase;
import com.sprout.budget.application.usecase.GetTransactionUseCase;
import com.sprout.budget.application.usecase.IngestTransactionsUseCase;
import com.sprout.budget.application.usecase.ListTransactionsUseCase;
import com.sprout.budget.application.usecase.UpdateTransactionCategoryUseCase;
import com.sprout.budget.application.usecase.UpdateTransactionUseCase;
import com.sprout.budget.domain.category.CategoryId;
import com.sprout.budget.domain.port.IdempotencyKeyRepository;
import com.sprout.budget.domain.tenant.TenantId;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.Optional;

@RestController
@RequestMapping("/api/v1/transactions")
@Tag(name = "Transactions")
public class TransactionController {

    private static final String CREATE_ENDPOINT = "POST /api/v1/transactions";
    private static final String WALLET_CAPTURE_ENDPOINT = "POST /api/v1/transactions/ingest/wallet";

    private final CreateTransactionUseCase createTransactionUseCase;
    private final UpdateTransactionUseCase updateTransactionUseCase;
    private final DeleteTransactionUseCase deleteTransactionUseCase;
    private final IngestTransactionsUseCase ingestTransactionsUseCase;
    private final ListTransactionsUseCase listTransactionsUseCase;
    private final GetTransactionUseCase getTransactionUseCase;
    private final UpdateTransactionCategoryUseCase updateTransactionCategoryUseCase;
    private final IdempotencyKeyRepository idempotencyKeyRepository;
    private final TenantContextPort tenantContext;
    private final ObjectMapper objectMapper;

    public TransactionController(
            CreateTransactionUseCase createTransactionUseCase,
            UpdateTransactionUseCase updateTransactionUseCase,
            DeleteTransactionUseCase deleteTransactionUseCase,
            IngestTransactionsUseCase ingestTransactionsUseCase,
            ListTransactionsUseCase listTransactionsUseCase,
            GetTransactionUseCase getTransactionUseCase,
            UpdateTransactionCategoryUseCase updateTransactionCategoryUseCase,
            IdempotencyKeyRepository idempotencyKeyRepository,
            TenantContextPort tenantContext,
            ObjectMapper objectMapper
    ) {
        this.createTransactionUseCase = createTransactionUseCase;
        this.updateTransactionUseCase = updateTransactionUseCase;
        this.deleteTransactionUseCase = deleteTransactionUseCase;
        this.ingestTransactionsUseCase = ingestTransactionsUseCase;
        this.listTransactionsUseCase = listTransactionsUseCase;
        this.getTransactionUseCase = getTransactionUseCase;
        this.updateTransactionCategoryUseCase = updateTransactionCategoryUseCase;
        this.idempotencyKeyRepository = idempotencyKeyRepository;
        this.tenantContext = tenantContext;
        this.objectMapper = objectMapper;
    }

    @GetMapping
    public Map<String, Object> list(
            @RequestParam(required = false) String cursor,
            @RequestParam(defaultValue = "50") int limit
    ) {
        TransactionPageResult page = listTransactionsUseCase.list(cursor, limit);
        List<TransactionResponse> items = page.transactions().stream()
                .map(TransactionResponse::from)
                .toList();
        return Map.of(
                "items", items,
                "nextCursor", page.nextCursor() == null ? "" : page.nextCursor()
        );
    }

    @GetMapping("/{id}")
    public ResponseEntity<TransactionResponse> get(@PathVariable String id) {
        return getTransactionUseCase.get(id)
                .map(tx -> ResponseEntity.ok(TransactionResponse.from(tx)))
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<IngestTransactionResponse> create(
            @Valid @RequestBody CreateTransactionRequest request,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKey
    ) throws JsonProcessingException {
        Optional<ResponseEntity<IngestTransactionResponse>> cached =
                replayIdempotent(idempotencyKey, CREATE_ENDPOINT);
        if (cached.isPresent()) {
            return cached.get();
        }

        IngestTransactionResult result = createTransactionUseCase.create(toCreateCommand(request));
        ResponseEntity<IngestTransactionResponse> response = toIngestResponse(result);
        storeIdempotent(idempotencyKey, CREATE_ENDPOINT, response);
        return response;
    }

    @PutMapping("/{id}")
    public ResponseEntity<TransactionResponse> update(
            @PathVariable String id,
            @Valid @RequestBody UpdateTransactionRequest request
    ) {
        try {
            return updateTransactionUseCase.update(id, toUpdateCommand(request))
                    .map(tx -> ResponseEntity.ok(TransactionResponse.from(tx)))
                    .orElse(ResponseEntity.notFound().build());
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().build();
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable String id) {
        return deleteTransactionUseCase.delete(id)
                ? ResponseEntity.noContent().build()
                : ResponseEntity.notFound().build();
    }

    @PatchMapping("/{id}/category")
    public ResponseEntity<TransactionResponse> updateCategory(
            @PathVariable String id,
            @Valid @RequestBody UpdateTransactionCategoryRequest request
    ) {
        try {
            return updateTransactionCategoryUseCase.updateCategory(id, request.categoryId())
                    .map(tx -> ResponseEntity.ok(TransactionResponse.from(tx)))
                    .orElse(ResponseEntity.notFound().build());
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().build();
        }
    }

    /**
     * Wallet capture endpoint for the Sprout Budget App Intent / Capture Wallet Transaction action.
     * Category is optional — merchant rules auto-categorize when omitted.
     */
    @GetMapping("/ingest/wallet/setup")
    public WalletCaptureSetupResponse walletCaptureSetup(HttpServletRequest request) {
        return WalletCaptureSetupResponse.forBaseUrl(baseUrl(request));
    }

    @PostMapping("/ingest/wallet")
    public ResponseEntity<IngestTransactionResponse> ingestWalletCapture(
            @Valid @RequestBody WalletCaptureRequest request,
            @RequestHeader(value = "Idempotency-Key", required = false) String idempotencyKey
    ) throws JsonProcessingException {
        Optional<ResponseEntity<IngestTransactionResponse>> cached =
                replayIdempotent(idempotencyKey, WALLET_CAPTURE_ENDPOINT);
        if (cached.isPresent()) {
            return cached.get();
        }

        IngestTransactionResult result = ingestTransactionsUseCase.ingestWalletCapture(toWalletCommand(request));
        ResponseEntity<IngestTransactionResponse> response = toIngestResponse(result);
        storeIdempotent(idempotencyKey, WALLET_CAPTURE_ENDPOINT, response);
        return response;
    }

    @PostMapping("/ingest/wallet/batch")
    public ResponseEntity<WalletCaptureBatchResponse> ingestWalletCaptureBatch(
            @Valid @RequestBody List<@Valid WalletCaptureRequest> requests
    ) {
        List<WalletCaptureCommand> commands = requests.stream().map(this::toWalletCommand).toList();
        return ResponseEntity.ok(WalletCaptureBatchResponse.from(
                ingestTransactionsUseCase.ingestWalletCaptureBatch(commands)
        ));
    }

    private CreateTransactionCommand toCreateCommand(CreateTransactionRequest request) {
        CategoryId explicitCategoryId = request.categoryId() != null && !request.categoryId().isBlank()
                ? CategoryId.parse(request.categoryId())
                : null;
        return new CreateTransactionCommand(
                request.merchant(),
                request.amount(),
                request.currency(),
                request.transactionDate(),
                request.source(),
                request.confidenceLevel(),
                request.description(),
                request.externalId(),
                request.location(),
                request.cardType(),
                request.accountId(),
                explicitCategoryId
        );
    }

    private UpdateTransactionCommand toUpdateCommand(UpdateTransactionRequest request) {
        CategoryId explicitCategoryId = request.categoryId() != null && !request.categoryId().isBlank()
                ? CategoryId.parse(request.categoryId())
                : null;
        boolean recategorize = request.recategorize() != null && request.recategorize();
        return new UpdateTransactionCommand(
                request.merchant(),
                request.amount(),
                request.currency(),
                request.transactionDate(),
                request.source(),
                request.confidenceLevel(),
                request.description(),
                request.externalId(),
                request.location(),
                request.cardType(),
                request.accountId(),
                explicitCategoryId,
                recategorize
        );
    }

    private WalletCaptureCommand toWalletCommand(WalletCaptureRequest request) {
        return new WalletCaptureCommand(
                request.name(),
                request.merchant(),
                request.amount(),
                request.date(),
                request.location(),
                request.categoryId(),
                request.category()
        );
    }

    private ResponseEntity<IngestTransactionResponse> toIngestResponse(IngestTransactionResult result) {
        IngestTransactionResponse body = IngestTransactionResponse.from(result);
        return switch (result.status()) {
            case "created", "review" -> ResponseEntity.status(HttpStatus.CREATED).body(body);
            case "duplicate" -> ResponseEntity.status(HttpStatus.CONFLICT).body(body);
            default -> ResponseEntity.unprocessableEntity().body(body);
        };
    }

    private Optional<ResponseEntity<IngestTransactionResponse>> replayIdempotent(
            String key,
            String endpoint
    ) throws JsonProcessingException {
        if (key == null || key.isBlank()) {
            return Optional.empty();
        }
        TenantId tenantId = tenantContext.currentTenantId();
        return idempotencyKeyRepository.findResponse(tenantId, key, endpoint)
                .map(json -> {
                    try {
                        IngestTransactionResponse body = objectMapper.readValue(json, IngestTransactionResponse.class);
                        HttpStatus status = "duplicate".equals(body.status())
                                ? HttpStatus.CONFLICT
                                : "skipped".equals(body.status())
                                ? HttpStatus.UNPROCESSABLE_ENTITY
                                : HttpStatus.CREATED;
                        return ResponseEntity.status(status).body(body);
                    } catch (JsonProcessingException ex) {
                        throw new IllegalStateException("Invalid idempotency payload", ex);
                    }
                });
    }

    private void storeIdempotent(
            String key,
            String endpoint,
            ResponseEntity<IngestTransactionResponse> response
    ) throws JsonProcessingException {
        if (key == null || key.isBlank() || response.getBody() == null) {
            return;
        }
        idempotencyKeyRepository.save(
                tenantContext.currentTenantId(),
                key,
                endpoint,
                objectMapper.writeValueAsString(response.getBody()),
                Instant.now().plus(24, ChronoUnit.HOURS)
        );
    }

    private static String baseUrl(HttpServletRequest request) {
        return request.getScheme() + "://" + request.getServerName()
                + (request.getServerPort() == 80 || request.getServerPort() == 443
                ? ""
                : ":" + request.getServerPort());
    }
}
