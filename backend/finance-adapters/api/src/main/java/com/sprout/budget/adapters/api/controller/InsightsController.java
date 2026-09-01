package com.sprout.budget.adapters.api.controller;

import com.sprout.budget.adapters.api.dto.CategoryInsightResponse;
import com.sprout.budget.adapters.api.dto.InsightsResponse;
import com.sprout.budget.adapters.api.dto.MerchantInsightResponse;
import com.sprout.budget.application.insights.InsightsPreset;
import com.sprout.budget.application.usecase.GetCategoryInsightUseCase;
import com.sprout.budget.application.usecase.GetInsightsUseCase;
import com.sprout.budget.application.usecase.GetMerchantInsightUseCase;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.LocalDate;
import java.time.format.DateTimeParseException;

@RestController
@RequestMapping("/api/v1/insights")
@Tag(name = "Insights")
public class InsightsController {

    private static final Logger log = LoggerFactory.getLogger(InsightsController.class);

    private final GetInsightsUseCase getInsightsUseCase;
    private final GetCategoryInsightUseCase getCategoryInsightUseCase;
    private final GetMerchantInsightUseCase getMerchantInsightUseCase;

    public InsightsController(
            GetInsightsUseCase getInsightsUseCase,
            GetCategoryInsightUseCase getCategoryInsightUseCase,
            GetMerchantInsightUseCase getMerchantInsightUseCase
    ) {
        this.getInsightsUseCase = getInsightsUseCase;
        this.getCategoryInsightUseCase = getCategoryInsightUseCase;
        this.getMerchantInsightUseCase = getMerchantInsightUseCase;
    }

    @GetMapping
    public InsightsResponse getInsights(
            @RequestParam(required = false) String preset,
            @RequestParam(required = false) String from,
            @RequestParam(required = false) String to
    ) {
        InsightsPreset resolvedPreset = resolvePreset(preset, from, to);
        LocalDate fromDate = parseOptionalDate(from);
        LocalDate toDate = parseOptionalDate(to);
        log.debug("Fetching insights preset={} from={} to={}", resolvedPreset, fromDate, toDate);
        return InsightsResponse.from(getInsightsUseCase.execute(resolvedPreset, fromDate, toDate));
    }

    @GetMapping("/categories/{id}")
    public ResponseEntity<CategoryInsightResponse> getCategoryInsight(
            @PathVariable String id,
            @RequestParam(required = false) String preset,
            @RequestParam(required = false) String from,
            @RequestParam(required = false) String to,
            @RequestParam(required = false) String cursor,
            @RequestParam(defaultValue = "50") int limit
    ) {
        InsightsPreset resolvedPreset = resolvePreset(preset, from, to);
        LocalDate fromDate = parseOptionalDate(from);
        LocalDate toDate = parseOptionalDate(to);
        log.debug("Fetching category insight id={} preset={}", id, resolvedPreset);
        return getCategoryInsightUseCase.execute(id, resolvedPreset, fromDate, toDate, cursor, limit)
                .map(CategoryInsightResponse::from)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    @GetMapping("/merchants/{merchant}")
    public ResponseEntity<MerchantInsightResponse> getMerchantInsight(
            @PathVariable String merchant,
            @RequestParam(required = false) String preset,
            @RequestParam(required = false) String from,
            @RequestParam(required = false) String to,
            @RequestParam(required = false) String cursor,
            @RequestParam(defaultValue = "50") int limit
    ) {
        InsightsPreset resolvedPreset = resolvePreset(preset, from, to);
        LocalDate fromDate = parseOptionalDate(from);
        LocalDate toDate = parseOptionalDate(to);
        log.debug("Fetching merchant insight merchant={} preset={}", merchant, resolvedPreset);
        return getMerchantInsightUseCase.execute(merchant, resolvedPreset, fromDate, toDate, cursor, limit)
                .map(MerchantInsightResponse::from)
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.notFound().build());
    }

    private static InsightsPreset resolvePreset(String preset, String from, String to) {
        if (preset != null && !preset.isBlank()) {
            return InsightsPreset.fromApi(preset);
        }
        if (from != null && !from.isBlank() && to != null && !to.isBlank()) {
            return InsightsPreset.CUSTOM;
        }
        return InsightsPreset.TRAILING_12_MONTHS;
    }

    private static LocalDate parseOptionalDate(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        try {
            return LocalDate.parse(value);
        } catch (DateTimeParseException ex) {
            throw new IllegalArgumentException("Invalid date: " + value);
        }
    }
}
