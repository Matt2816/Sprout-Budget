package com.sprout.budget.adapters.api.logging;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class ApiWebLoggingConfig implements WebMvcConfigurer {

    private final ControllerLoggingInterceptor controllerLoggingInterceptor;

    public ApiWebLoggingConfig(ControllerLoggingInterceptor controllerLoggingInterceptor) {
        this.controllerLoggingInterceptor = controllerLoggingInterceptor;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(controllerLoggingInterceptor)
                .addPathPatterns("/api/**");
    }
}
