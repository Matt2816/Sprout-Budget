package com.sprout.budget.adapters.api.controller;

import com.sprout.budget.adapters.api.dto.CategoryResponse;
import com.sprout.budget.adapters.api.dto.CategorySummaryListResponse;
import com.sprout.budget.adapters.api.dto.CreateCategoryRequest;
import com.sprout.budget.adapters.api.dto.UpdateCategoryRequest;
import com.sprout.budget.application.command.CreateCategoryCommand;
import com.sprout.budget.application.command.UpdateCategoryCommand;
import com.sprout.budget.application.usecase.GetCategorySummariesUseCase;
import com.sprout.budget.application.usecase.ManageCategoriesUseCase;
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
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.time.YearMonth;
import java.util.List;

@RestController
@RequestMapping("/api/v1/categories")
@Tag(name = "Categories")
public class CategoryController {

    private static final Logger log = LoggerFactory.getLogger(CategoryController.class);

    private final ManageCategoriesUseCase manageCategoriesUseCase;
    private final GetCategorySummariesUseCase getCategorySummariesUseCase;

    public CategoryController(
            ManageCategoriesUseCase manageCategoriesUseCase,
            GetCategorySummariesUseCase getCategorySummariesUseCase
    ) {
        this.manageCategoriesUseCase = manageCategoriesUseCase;
        this.getCategorySummariesUseCase = getCategorySummariesUseCase;
    }

    @GetMapping
    public List<CategoryResponse> list() {
        log.debug("Listing categories");
        return manageCategoriesUseCase.list().stream()
                .map(CategoryResponse::from)
                .toList();
    }

    @GetMapping("/summary")
    public CategorySummaryListResponse summary(@RequestParam(required = false) String month) {
        YearMonth target = month == null || month.isBlank()
                ? YearMonth.now()
                : YearMonth.parse(month);
        log.debug("Fetching category summary month={}", target);
        return CategorySummaryListResponse.from(getCategorySummariesUseCase.execute(target));
    }

    @GetMapping("/{id}")
    public ResponseEntity<CategoryResponse> get(@PathVariable String id) {
        log.debug("Fetching category id={}", id);
        return manageCategoriesUseCase.get(id)
                .map(category -> ResponseEntity.ok(CategoryResponse.from(category)))
                .orElseGet(() -> {
                    log.info("Category not found id={}", id);
                    return ResponseEntity.notFound().build();
                });
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public CategoryResponse create(@Valid @RequestBody CreateCategoryRequest request) {
        log.info("Creating category name={} slug={}", request.name(), request.slug());
        CategoryResponse response = CategoryResponse.from(manageCategoriesUseCase.create(
                new CreateCategoryCommand(
                        request.name(),
                        request.slug(),
                        request.icon(),
                        request.color(),
                        request.sortOrder(),
                        request.monthlyBudget()
                )
        ));
        log.info("Created category id={} name={}", response.id(), response.name());
        return response;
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
                    request.sortOrder(),
                    request.monthlyBudget()
            ))
                    .map(category -> {
                        log.info("Updated category id={}", id);
                        return ResponseEntity.ok(CategoryResponse.from(category));
                    })
                    .orElseGet(() -> {
                        log.info("Update failed, category not found id={}", id);
                        return ResponseEntity.notFound().build();
                    });
        } catch (IllegalArgumentException ex) {
            log.warn("Update category rejected id={} reason={}", id, ex.getMessage());
            return ResponseEntity.badRequest().build();
        }
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(@PathVariable String id) {
        try {
            if (manageCategoriesUseCase.delete(id)) {
                log.info("Deleted category id={}", id);
                return ResponseEntity.noContent().build();
            }
            log.info("Delete failed, category not found id={}", id);
            return ResponseEntity.notFound().build();
        } catch (IllegalArgumentException ex) {
            log.warn("Delete category rejected id={} reason={}", id, ex.getMessage());
            return ResponseEntity.badRequest().build();
        }
    }
}
