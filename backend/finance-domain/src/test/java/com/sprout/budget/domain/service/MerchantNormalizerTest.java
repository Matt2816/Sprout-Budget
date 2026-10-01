package com.sprout.budget.domain.service;

import com.sprout.budget.domain.merchant.config.MerchantRulePack;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class MerchantNormalizerTest {

    private final MerchantNormalizer normalizer = new MerchantNormalizer(MerchantRulePack.loadDefaults());

    @Test
    void stripsStoreNumbers() {
        assertEquals("WENDYS", normalizer.baseNormalize("Wendys 6758"));
    }

    @Test
    void expandsTimsToTimHortons() {
        assertEquals("TIM HORTONS", normalizer.normalize("TIMS #4021 ON"));
    }

    @Test
    void canonicalizesAmazonPrefix() {
        assertEquals("AMAZON", normalizer.normalize("AMZN MKTP CA"));
    }

    @Test
    void stripsTrailingCountryNames() {
        assertEquals("CHIPOTLE MEXICAN GRILL", normalizer.normalize("Chipotle Mexican Grill Canada"));
        assertEquals("CHIPOTLE MEXICAN GRILL", normalizer.normalize("Chipotle Mexican Grill Toronto"));
    }

    @Test
    void normalizesWhitespaceAndCase() {
        assertEquals("STARBUCKS", normalizer.baseNormalize("  starbucks  "));
    }
}
