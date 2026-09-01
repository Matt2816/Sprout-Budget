package com.sprout.budget.adapters.api.config;

import com.sprout.budget.application.config.DomainServices;
import com.sprout.budget.application.config.CurrencyResolver;
import com.sprout.budget.application.port.DefaultCurrencyPort;
import com.sprout.budget.application.port.WalletNoteParserPort;
import com.sprout.budget.application.usecase.BulkImportTransactionsUseCase;
import com.sprout.budget.application.usecase.CreateTransactionUseCase;
import com.sprout.budget.application.usecase.DeleteTransactionUseCase;
import com.sprout.budget.application.usecase.GetCategorySummariesUseCase;
import com.sprout.budget.application.usecase.GetCategoryInsightUseCase;
import com.sprout.budget.application.usecase.GetInsightsUseCase;
import com.sprout.budget.application.usecase.GetMerchantInsightUseCase;
import com.sprout.budget.application.usecase.GetTransactionUseCase;
import com.sprout.budget.application.usecase.IngestTransactionsUseCase;
import com.sprout.budget.application.usecase.ListCategoriesUseCase;
import com.sprout.budget.application.usecase.ListRecurringSummaryUseCase;
import com.sprout.budget.application.usecase.ListTransactionsUseCase;
import com.sprout.budget.application.usecase.ManageCategoriesUseCase;
import com.sprout.budget.application.usecase.LearnMerchantRuleUseCase;
import com.sprout.budget.application.usecase.ManageMerchantRulesUseCase;
import com.sprout.budget.application.usecase.ManageRecurringUseCase;
import com.sprout.budget.application.usecase.ProcessDueRecurringUseCase;
import com.sprout.budget.application.usecase.UpdateTransactionCategoryUseCase;
import com.sprout.budget.application.usecase.UpdateTransactionUseCase;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.application.port.ClockPort;
import com.sprout.budget.domain.port.CategoryRepository;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.port.RecurringOccurrenceRepository;
import com.sprout.budget.domain.port.RecurringTransactionRepository;
import com.sprout.budget.domain.port.TransactionRepository;
import com.sprout.budget.domain.service.DedupeService;
import com.sprout.budget.domain.service.MerchantCategorizationService;
import com.sprout.budget.domain.service.MerchantNormalizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class ApplicationUseCaseConfig {

    @Bean
    MerchantNormalizer merchantNormalizer() {
        return DomainServices.merchantNormalizer();
    }

    @Bean
    DedupeService dedupeService(MerchantNormalizer merchantNormalizer) {
        return DomainServices.dedupeService(merchantNormalizer);
    }

    @Bean
    MerchantCategorizationService merchantCategorizationService(MerchantNormalizer merchantNormalizer) {
        return DomainServices.categorizationService(merchantNormalizer);
    }

    @Bean
    CurrencyResolver currencyResolver(DefaultCurrencyPort defaultCurrencyPort) {
        return new CurrencyResolver(defaultCurrencyPort);
    }

    @Bean
    IngestTransactionsUseCase ingestTransactionsUseCase(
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
        return new IngestTransactionsUseCase(
                tenantContext,
                transactionRepository,
                merchantRuleRepository,
                categoryRepository,
                merchantNormalizer,
                dedupeService,
                categorizationService,
                walletNoteParser,
                currencyResolver
        );
    }

    @Bean
    ListTransactionsUseCase listTransactionsUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        return new ListTransactionsUseCase(tenantContext, transactionRepository);
    }

    @Bean
    GetTransactionUseCase getTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        return new GetTransactionUseCase(tenantContext, transactionRepository);
    }

    @Bean
    LearnMerchantRuleUseCase learnMerchantRuleUseCase(
            MerchantRuleRepository merchantRuleRepository,
            TransactionRepository transactionRepository,
            MerchantNormalizer merchantNormalizer,
            MerchantCategorizationService categorizationService
    ) {
        return new LearnMerchantRuleUseCase(
                merchantRuleRepository,
                transactionRepository,
                merchantNormalizer,
                categorizationService
        );
    }

    @Bean
    UpdateTransactionCategoryUseCase updateTransactionCategoryUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            CategoryRepository categoryRepository,
            LearnMerchantRuleUseCase learnMerchantRuleUseCase
    ) {
        return new UpdateTransactionCategoryUseCase(
                tenantContext,
                transactionRepository,
                categoryRepository,
                learnMerchantRuleUseCase
        );
    }

    @Bean
    ListCategoriesUseCase listCategoriesUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository
    ) {
        return new ListCategoriesUseCase(tenantContext, categoryRepository);
    }

    @Bean
    ManageMerchantRulesUseCase manageMerchantRulesUseCase(
            TenantContextPort tenantContext,
            com.sprout.budget.application.port.UserContextPort userContext,
            MerchantRuleRepository merchantRuleRepository,
            CategoryRepository categoryRepository,
            MerchantCategorizationService categorizationService
    ) {
        return new ManageMerchantRulesUseCase(
                tenantContext,
                userContext,
                merchantRuleRepository,
                categoryRepository,
                categorizationService
        );
    }

    @Bean
    BulkImportTransactionsUseCase bulkImportTransactionsUseCase(
            IngestTransactionsUseCase ingestTransactionsUseCase
    ) {
        return new BulkImportTransactionsUseCase(ingestTransactionsUseCase);
    }

    @Bean
    CreateTransactionUseCase createTransactionUseCase(
            IngestTransactionsUseCase ingestTransactionsUseCase,
            CurrencyResolver currencyResolver
    ) {
        return new CreateTransactionUseCase(ingestTransactionsUseCase, currencyResolver);
    }

    @Bean
    UpdateTransactionUseCase updateTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            CategoryRepository categoryRepository,
            MerchantRuleRepository merchantRuleRepository,
            MerchantNormalizer merchantNormalizer,
            DedupeService dedupeService,
            MerchantCategorizationService categorizationService,
            CurrencyResolver currencyResolver,
            LearnMerchantRuleUseCase learnMerchantRuleUseCase
    ) {
        return new UpdateTransactionUseCase(
                tenantContext,
                transactionRepository,
                categoryRepository,
                merchantRuleRepository,
                merchantNormalizer,
                dedupeService,
                categorizationService,
                currencyResolver,
                learnMerchantRuleUseCase
        );
    }

    @Bean
    DeleteTransactionUseCase deleteTransactionUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository
    ) {
        return new DeleteTransactionUseCase(tenantContext, transactionRepository);
    }

    @Bean
    ManageCategoriesUseCase manageCategoriesUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository
    ) {
        return new ManageCategoriesUseCase(tenantContext, categoryRepository, transactionRepository);
    }

    @Bean
    GetCategorySummariesUseCase getCategorySummariesUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository
    ) {
        return new GetCategorySummariesUseCase(tenantContext, categoryRepository, transactionRepository);
    }

    @Bean
    ProcessDueRecurringUseCase processDueRecurringUseCase(
            RecurringTransactionRepository recurringTransactionRepository,
            RecurringOccurrenceRepository recurringOccurrenceRepository,
            IngestTransactionsUseCase ingestTransactionsUseCase,
            ClockPort clockPort
    ) {
        return new ProcessDueRecurringUseCase(
                recurringTransactionRepository,
                recurringOccurrenceRepository,
                ingestTransactionsUseCase,
                clockPort
        );
    }

    @Bean
    ManageRecurringUseCase manageRecurringUseCase(
            TenantContextPort tenantContext,
            RecurringTransactionRepository recurringTransactionRepository,
            CategoryRepository categoryRepository,
            CurrencyResolver currencyResolver,
            ClockPort clockPort,
            ProcessDueRecurringUseCase processDueRecurringUseCase
    ) {
        return new ManageRecurringUseCase(
                tenantContext,
                recurringTransactionRepository,
                categoryRepository,
                currencyResolver,
                clockPort,
                processDueRecurringUseCase
        );
    }

    @Bean
    ListRecurringSummaryUseCase listRecurringSummaryUseCase(
            TenantContextPort tenantContext,
            RecurringTransactionRepository recurringTransactionRepository,
            CategoryRepository categoryRepository
    ) {
        return new ListRecurringSummaryUseCase(
                tenantContext,
                recurringTransactionRepository,
                categoryRepository
        );
    }

    @Bean
    GetInsightsUseCase getInsightsUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository,
            ClockPort clockPort
    ) {
        return new GetInsightsUseCase(
                tenantContext,
                categoryRepository,
                transactionRepository,
                clockPort
        );
    }

    @Bean
    GetCategoryInsightUseCase getCategoryInsightUseCase(
            TenantContextPort tenantContext,
            CategoryRepository categoryRepository,
            TransactionRepository transactionRepository,
            GetInsightsUseCase getInsightsUseCase,
            ClockPort clockPort
    ) {
        return new GetCategoryInsightUseCase(
                tenantContext,
                categoryRepository,
                transactionRepository,
                getInsightsUseCase,
                clockPort
        );
    }

    @Bean
    GetMerchantInsightUseCase getMerchantInsightUseCase(
            TenantContextPort tenantContext,
            TransactionRepository transactionRepository,
            ClockPort clockPort
    ) {
        return new GetMerchantInsightUseCase(
                tenantContext,
                transactionRepository,
                clockPort
        );
    }
}
