package com.sprout.budget.security;

import com.sprout.budget.application.command.RegisterUserCommand;
import com.sprout.budget.application.result.AuthTokenPair;
import com.sprout.budget.application.usecase.auth.RegisterUserUseCase;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class RegisterUserService {

    private final RegisterUserUseCase registerUserUseCase;

    public RegisterUserService(RegisterUserUseCase registerUserUseCase) {
        this.registerUserUseCase = registerUserUseCase;
    }

    @Transactional
    public AuthTokenPair register(RegisterUserCommand command) {
        return registerUserUseCase.execute(command);
    }
}
