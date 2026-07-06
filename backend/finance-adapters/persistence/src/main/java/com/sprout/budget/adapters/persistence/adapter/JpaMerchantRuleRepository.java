package com.sprout.budget.adapters.persistence.adapter;

import com.sprout.budget.adapters.persistence.jpa.MerchantRuleJpaRepository;
import com.sprout.budget.adapters.persistence.mapper.PersistenceMapper;
import com.sprout.budget.domain.merchant.MerchantRule;
import com.sprout.budget.domain.merchant.MerchantRuleId;
import com.sprout.budget.domain.port.MerchantRuleRepository;
import com.sprout.budget.domain.tenant.TenantId;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Optional;

@Repository
public class JpaMerchantRuleRepository implements MerchantRuleRepository {

    private final MerchantRuleJpaRepository jpaRepository;

    public JpaMerchantRuleRepository(MerchantRuleJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public List<MerchantRule> findActiveForTenant(TenantId tenantId) {
        return jpaRepository.findActiveForTenant(tenantId.value()).stream()
                .map(PersistenceMapper::toDomain)
                .toList();
    }

    @Override
    public Optional<MerchantRule> findById(TenantId tenantId, MerchantRuleId ruleId) {
        return jpaRepository.findByTenantIdAndId(tenantId.value(), ruleId.value())
                .map(PersistenceMapper::toDomain);
    }

    @Override
    public MerchantRule save(MerchantRule rule) {
        return PersistenceMapper.toDomain(
                jpaRepository.save(PersistenceMapper.toEntity(rule))
        );
    }

    @Override
    public List<MerchantRule> findAllForTenant(TenantId tenantId) {
        return jpaRepository.findAllForTenant(tenantId.value()).stream()
                .map(PersistenceMapper::toDomain)
                .toList();
    }

    @Override
    public Optional<MerchantRule> findByIdIncludingGlobal(MerchantRuleId ruleId) {
        return jpaRepository.findById(ruleId.value())
                .map(PersistenceMapper::toDomain);
    }

    @Override
    @Transactional
    public boolean delete(MerchantRuleId ruleId) {
        if (!jpaRepository.existsById(ruleId.value())) {
            return false;
        }
        jpaRepository.deleteById(ruleId.value());
        return true;
    }
}
