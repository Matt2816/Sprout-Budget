package com.sprout.budget.adapters.api.controller;

import com.sprout.budget.adapters.api.dto.CreateRecurringRequest;
import com.sprout.budget.adapters.api.dto.RecurringResponse;
import com.sprout.budget.adapters.api.dto.RecurringSummaryListResponse;
import com.sprout.budget.adapters.api.dto.SetRecurringActiveRequest;
import com.sprout.budget.adapters.api.dto.UpdateRecurringRequest;
import com.sprout.budget.application.command.CreateRecurringCommand;
import com.sprout.budget.application.command.UpdateRecurringCommand;
import com.sprout.budget.application.usecase.ListRecurringSummaryUseCase;
import com.sprout.budget.application.usecase.ManageRecurringUseCase;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.recurring.RecurringTransaction;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.YearMonth;

@RestController
@RequestMapping("/api/v1/recurring")
@Tag(name = "Recurring")
public class RecurringController {

    private static final Logger log = LoggerFactory.getLogger(RecurringController.class);

    private final ManageRecurringUseCase manageRecurringUseCase;
    private final ListRecurringSummaryUseCase listRecurringSummaryUseCase;
    private final CategoryRepository categoryRepository;

    public RecurringController(
            ManageRecurringUseCase manageRecurringUseCase,
            ListRecurringSummaryUseCase listRecurringSummaryUseCase,
            CategoryRepository categoryRepository
    ) {
        this.manageRecurringUseCase = manageRecurringUseCase;
        this.listRecurringSummaryUseCase = listRecurringSummaryUseCase;
        this.categoryRepository = categoryRepository;
    }

    @GetMapping
    public RecurringSummaryListResponse list(@RequestParam(required = false) String month) {
        YearMonth target = month == null || month.isBlank()
                ? YearMonth.now()
                : YearMonth.parse(month);
        log.debug("Listing recurring items month={}", target);
        return RecurringSummaryListResponse.from(listRecurringSummaryUseCase.execute(target));
    }

    @GetMapping("/{id}")
    public ResponseEntity<RecurringResponse> get(@PathVariable String id) {
        log.debug("Fetching recurring id={}", id);
        return manageRecurringUseCase.get(id)
                .map(this::toResponse)
                .map(ResponseEntity::ok)
                .orElseGet(() -> {
                    log.info("Recurring not found id={}", id);
                    return ResponseEntity.notFound().build();
                });
    }

    @PostMapping
    public ResponseEntity<RecurringResponse> create(@Valid @RequestBody CreateRecurringRequest request) {
        log.info("Creating recurring name={} type={}", request.name(), request.type());
        try {
            RecurringTransaction created = manageRecurringUseCase.create(new CreateRecurringCommand(
                    request.type(),
                    request.name(),
                    request.amount(),
                    request.currency(),
                    request.frequency(),
                    request.nextDate(),
                    request.categoryId(),
                    request.active(),
                    request.backloadFrom()
            ));
            return ResponseEntity.status(HttpStatus.CREATED).body(toResponse(created));
        } catch (IllegalArgumentException ex) {
            log.warn("Create recurring rejected reason={}", ex.getMessage());
            return ResponseEntity.badRequest().build();
        }
    }

    @PutMapping("/{id}")
    public ResponseEntity<RecurringResponse> update(
            @PathVariable String id,
            @Valid @RequestBody UpdateRecurringRequest request
    ) {
        try {
            return manageRecurringUseCase.update(id, new UpdateRecurringCommand(
                    request.type(),
                    request.name(),
                    request.amount(),
                    request.currency(),
                    request.frequency(),
                    request.nextDate(),
                    request.categoryId(),
                    request.active(),
                    request.backloadFrom()
            ))
                    .map(recurring -> {
                        log.info("Updated recurring id={}", id);
                        return ResponseEntity.ok(toResponse(recurring));
                    })
                    .orElseGet(() -> {
                        log.info("Update failed, recurring not found id={}", id);
                        return ResponseEntity.notFound().build();
                    });
        } catch (IllegalArgumentException ex) {
            log.warn("Update recurring rejected id={} reason={}", id, ex.getMessage());
            return ResponseEntity.badRequest().build();
        }
    }

    @PatchMapping("/{id}/active")
    public ResponseEntity<RecurringResponse> setActive(
            @PathVariable String id,
            @Valid @RequestBody SetRecurringActiveRequest request
    ) {
        try {
            return manageRecurringUseCase.setActive(id, request.active())
                    .map(recurring -> {
                        log.info("Recurring active={} id={}", request.active(), id);
                        return ResponseEntity.ok(toResponse(recurring));
                    })
                    .orElseGet(() -> ResponseEntity.notFound().build());
        } catch (IllegalArgumentException ex) {
            log.warn("Set recurring active rejected id={} reason={}", id, ex.getMessage());
            return ResponseEntity.badRequest().build();
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable String id) {
        if (manageRecurringUseCase.delete(id)) {
            log.info("Deleted recurring id={}", id);
            return ResponseEntity.noContent().build();
        }
        log.info("Delete failed, recurring not found id={}", id);
        return ResponseEntity.notFound().build();
    }

    private RecurringResponse toResponse(RecurringTransaction recurring) {
        String categoryName = null;
        String categorySlug = null;
        if (recurring.categoryId() != null) {
            var category = categoryRepository.findById(recurring.tenantId(), recurring.categoryId());
            if (category.isPresent()) {
                categoryName = category.get().name();
                categorySlug = category.get().slug();
            }
        }
        return RecurringResponse.from(recurring, categoryName, categorySlug);
    }
}
