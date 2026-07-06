package com.sprout.budget.adapters.api.controller;

import com.sprout.budget.adapters.api.dto.CreateMerchantRuleRequest;
import com.sprout.budget.adapters.api.dto.MerchantRuleResponse;
import com.sprout.budget.adapters.api.dto.UpdateMerchantRuleRequest;
import com.sprout.budget.application.command.CreateMerchantRuleCommand;
import com.sprout.budget.application.command.UpdateMerchantRuleCommand;
import com.sprout.budget.application.usecase.ManageMerchantRulesUseCase;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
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

    private final ManageMerchantRulesUseCase manageMerchantRulesUseCase;

    public MerchantRuleController(ManageMerchantRulesUseCase manageMerchantRulesUseCase) {
        this.manageMerchantRulesUseCase = manageMerchantRulesUseCase;
    }

    @GetMapping
    public List<MerchantRuleResponse> list() {
        return manageMerchantRulesUseCase.listAll().stream()
                .map(MerchantRuleResponse::from)
                .toList();
    }

    @GetMapping("/{id}")
    public ResponseEntity<MerchantRuleResponse> get(@PathVariable String id) {
        return manageMerchantRulesUseCase.get(id)
                .map(rule -> ResponseEntity.ok(MerchantRuleResponse.from(rule)))
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public MerchantRuleResponse create(@Valid @RequestBody CreateMerchantRuleRequest request) {
        return MerchantRuleResponse.from(manageMerchantRulesUseCase.create(
                new CreateMerchantRuleCommand(
                        request.pattern(),
                        request.categoryId(),
                        request.matchType(),
                        request.priority()
                )
        ));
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
                    .map(rule -> ResponseEntity.ok(MerchantRuleResponse.from(rule)))
                    .orElse(ResponseEntity.notFound().build());
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().build();
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable String id) {
        return manageMerchantRulesUseCase.delete(id)
                ? ResponseEntity.noContent().build()
                : ResponseEntity.notFound().build();
    }
}
