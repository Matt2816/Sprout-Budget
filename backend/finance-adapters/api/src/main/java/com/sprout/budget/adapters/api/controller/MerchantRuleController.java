package com.sprout.budget.adapters.api.controller;

import com.sprout.budget.adapters.api.dto.CreateMerchantRuleRequest;
import com.sprout.budget.adapters.api.dto.MerchantRuleResponse;
import com.sprout.budget.adapters.api.dto.UpdateMerchantRuleRequest;
import com.sprout.budget.application.command.CreateMerchantRuleCommand;
import com.sprout.budget.application.command.UpdateMerchantRuleCommand;
import com.sprout.budget.application.usecase.ManageMerchantRulesUseCase;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/merchant-rules")
@Tag(name = "Merchant Rules")
public class MerchantRuleController {

    private static final Logger log = LoggerFactory.getLogger(MerchantRuleController.class);

    private final ManageMerchantRulesUseCase manageMerchantRulesUseCase;

    public MerchantRuleController(ManageMerchantRulesUseCase manageMerchantRulesUseCase) {
        this.manageMerchantRulesUseCase = manageMerchantRulesUseCase;
    }

    @GetMapping
    public List<MerchantRuleResponse> list() {
        log.debug("Listing merchant rules");
        return manageMerchantRulesUseCase.listAll().stream()
                .map(MerchantRuleResponse::from)
                .toList();
    }

    @GetMapping("/{id}")
    public ResponseEntity<MerchantRuleResponse> get(@PathVariable String id) {
        log.debug("Fetching merchant rule id={}", id);
        return manageMerchantRulesUseCase.get(id)
                .map(rule -> ResponseEntity.ok(MerchantRuleResponse.from(rule)))
                .orElseGet(() -> {
                    log.info("Merchant rule not found id={}", id);
                    return ResponseEntity.notFound().build();
                });
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public MerchantRuleResponse create(@Valid @RequestBody CreateMerchantRuleRequest request) {
        log.info("Creating merchant rule pattern={} categoryId={}", request.pattern(), request.categoryId());
        MerchantRuleResponse response = MerchantRuleResponse.from(manageMerchantRulesUseCase.create(
                new CreateMerchantRuleCommand(
                        request.pattern(),
                        request.categoryId(),
                        request.matchType(),
                        request.priority()
                )
        ));
        log.info("Created merchant rule id={} pattern={}", response.id(), response.pattern());
        return response;
    }

    @PutMapping("/{id}")
    public ResponseEntity<MerchantRuleResponse> update(
            @PathVariable String id,
            @Valid @RequestBody UpdateMerchantRuleRequest request
    ) {
        try {
            return manageMerchantRulesUseCase.update(id, new UpdateMerchantRuleCommand(
                    request.pattern(),
                    request.categoryId(),
                    request.matchType(),
                    request.priority(),
                    request.enabled()
            ))
                    .map(rule -> {
                        log.info("Updated merchant rule id={}", id);
                        return ResponseEntity.ok(MerchantRuleResponse.from(rule));
                    })
                    .orElseGet(() -> {
                        log.info("Update failed, merchant rule not found id={}", id);
                        return ResponseEntity.notFound().build();
                    });
        } catch (IllegalArgumentException ex) {
            log.warn("Update merchant rule rejected id={} reason={}", id, ex.getMessage());
            return ResponseEntity.badRequest().build();
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable String id) {
        if (manageMerchantRulesUseCase.delete(id)) {
            log.info("Deleted merchant rule id={}", id);
            return ResponseEntity.noContent().build();
        }
        log.info("Delete failed, merchant rule not found id={}", id);
        return ResponseEntity.notFound().build();
    }
}
