package com.sprout.budget.adapters.persistence.tenant;

import com.sprout.budget.application.port.AuthEnforcementPort;
import com.sprout.budget.application.port.TenantContextPort;
import com.sprout.budget.domain.tenant.TenantId;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import java.util.Optional;
import org.aspectj.lang.ProceedingJoinPoint;
import org.aspectj.lang.annotation.Aspect;
import org.aspectj.lang.annotation.Around;
import org.springframework.stereotype.Component;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Sets {@code app.current_tenant_id} for Postgres RLS inside tenant-scoped persistence transactions.
 */
@Aspect
@Component
public class TenantRlsSessionAspect {

    @PersistenceContext
    private EntityManager entityManager;

    private final TenantContextPort tenantContext;
    private final AuthEnforcementPort authEnforcement;
    private final TransactionTemplate transactionTemplate;

    public TenantRlsSessionAspect(
            TenantContextPort tenantContext,
            AuthEnforcementPort authEnforcement,
            PlatformTransactionManager transactionManager
    ) {
        this.tenantContext = tenantContext;
        this.authEnforcement = authEnforcement;
        this.transactionTemplate = new TransactionTemplate(transactionManager);
    }

    @Around("execution(* com.sprout.budget.adapters.persistence.adapter..*(..))")
    public Object applyTenantRls(ProceedingJoinPoint joinPoint) throws Throwable {
        Optional<TenantId> tenantIdOpt = tenantContext.currentTenantIdOpt();
        if (tenantIdOpt.isEmpty()) {
            if (authEnforcement.isEnforced()) {
                return joinPoint.proceed();
            }
            tenantIdOpt = Optional.of(TenantId.BOOTSTRAP);
        }
        TenantId tenantId = tenantIdOpt.get();
        return transactionTemplate.execute(status -> {
            applyTenantRls(tenantId);
            try {
                return joinPoint.proceed();
            } catch (RuntimeException | Error ex) {
                throw ex;
            } catch (Throwable ex) {
                throw new IllegalStateException(ex);
            }
        });
    }

    private void applyTenantRls(TenantId tenantId) {
        entityManager.createNativeQuery("SELECT set_config('app.current_tenant_id', :tenantId, true)")
                .setParameter("tenantId", tenantId.value().toString())
                .getSingleResult();
    }
}
