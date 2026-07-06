package com.sprout.budget.adapters.api.controller;

import com.sprout.budget.adapters.api.dto.CategoryResponse;
import com.sprout.budget.adapters.api.dto.CreateCategoryRequest;
import com.sprout.budget.adapters.api.dto.UpdateCategoryRequest;
import com.sprout.budget.application.command.CreateCategoryCommand;
import com.sprout.budget.application.command.UpdateCategoryCommand;
import com.sprout.budget.application.usecase.ManageCategoriesUseCase;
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
@RequestMapping("/api/v1/categories")
@Tag(name = "Categories")
public class CategoryController {

    private final ManageCategoriesUseCase manageCategoriesUseCase;

    public CategoryController(ManageCategoriesUseCase manageCategoriesUseCase) {
        this.manageCategoriesUseCase = manageCategoriesUseCase;
    }

    @GetMapping
    public List<CategoryResponse> list() {
        return manageCategoriesUseCase.list().stream()
                .map(CategoryResponse::from)
                .toList();
    }

    @GetMapping("/{id}")
    public ResponseEntity<CategoryResponse> get(@PathVariable String id) {
        return manageCategoriesUseCase.get(id)
                .map(category -> ResponseEntity.ok(CategoryResponse.from(category)))
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public CategoryResponse create(@Valid @RequestBody CreateCategoryRequest request) {
        return CategoryResponse.from(manageCategoriesUseCase.create(
                new CreateCategoryCommand(
                        request.name(),
                        request.slug(),
                        request.icon(),
                        request.color(),
                        request.sortOrder()
                )
        ));
    }

    @PutMapping("/{id}")
    public ResponseEntity<CategoryResponse> update(
            @PathVariable String id,
            @Valid @RequestBody UpdateCategoryRequest request
    ) {
        try {
            return manageCategoriesUseCase.update(id, new UpdateCategoryCommand(
                    request.name(),
                    request.slug(),
                    request.icon(),
                    request.color(),
                    request.sortOrder()
            ))
                    .map(category -> ResponseEntity.ok(CategoryResponse.from(category)))
                    .orElse(ResponseEntity.notFound().build());
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().build();
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable String id) {
        try {
            return manageCategoriesUseCase.delete(id)
                    ? ResponseEntity.noContent().build()
                    : ResponseEntity.notFound().build();
        } catch (IllegalArgumentException ex) {
            return ResponseEntity.badRequest().build();
        }
    }
}
