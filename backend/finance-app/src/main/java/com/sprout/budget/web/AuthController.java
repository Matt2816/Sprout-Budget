package com.sprout.budget.web;

import com.sprout.budget.application.command.LoginCommand;
import com.sprout.budget.application.command.RegisterUserCommand;
import com.sprout.budget.application.exception.AuthException;
import com.sprout.budget.application.result.AuthConfigResult;
import com.sprout.budget.application.result.AuthTokenPair;
import com.sprout.budget.application.result.UserProfileResult;
import com.sprout.budget.application.usecase.auth.ExchangeAuthCodeUseCase;
import com.sprout.budget.application.usecase.auth.GetAuthConfigUseCase;
import com.sprout.budget.application.usecase.auth.GetMeUseCase;
import com.sprout.budget.application.usecase.auth.ListSessionsUseCase;
import com.sprout.budget.application.usecase.auth.LoginUseCase;
import com.sprout.budget.application.usecase.auth.LogoutAllUseCase;
import com.sprout.budget.application.usecase.auth.LogoutUseCase;
import com.sprout.budget.application.usecase.auth.RefreshSessionUseCase;
import com.sprout.budget.security.RegisterUserService;
import com.sprout.budget.application.usecase.auth.RequestPasswordResetUseCase;
import com.sprout.budget.application.usecase.auth.ResetPasswordUseCase;
import com.sprout.budget.application.usecase.auth.RevokeSessionUseCase;
import com.sprout.budget.security.Auth0OAuthService;
import com.sprout.budget.web.dto.AuthConfigResponse;
import com.sprout.budget.web.dto.AuthTokenResponse;
import com.sprout.budget.web.dto.LoginRequest;
import com.sprout.budget.web.dto.RefreshRequest;
import com.sprout.budget.web.dto.RegisterRequest;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.net.URI;
import java.util.Map;
import java.util.Optional;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private final GetAuthConfigUseCase getAuthConfigUseCase;
    private final RegisterUserService registerUserService;
    private final LoginUseCase loginUseCase;
    private final RefreshSessionUseCase refreshSessionUseCase;
    private final LogoutUseCase logoutUseCase;
    private final LogoutAllUseCase logoutAllUseCase;
    private final GetMeUseCase getMeUseCase;
    private final RequestPasswordResetUseCase requestPasswordResetUseCase;
    private final ResetPasswordUseCase resetPasswordUseCase;
    private final ListSessionsUseCase listSessionsUseCase;
    private final RevokeSessionUseCase revokeSessionUseCase;
    private final ExchangeAuthCodeUseCase exchangeAuthCodeUseCase;
    private final ObjectProvider<Auth0OAuthService> auth0OAuthService;

    public AuthController(
            GetAuthConfigUseCase getAuthConfigUseCase,
            RegisterUserService registerUserService,
            LoginUseCase loginUseCase,
            RefreshSessionUseCase refreshSessionUseCase,
            LogoutUseCase logoutUseCase,
            LogoutAllUseCase logoutAllUseCase,
            GetMeUseCase getMeUseCase,
            RequestPasswordResetUseCase requestPasswordResetUseCase,
            ResetPasswordUseCase resetPasswordUseCase,
            ListSessionsUseCase listSessionsUseCase,
            RevokeSessionUseCase revokeSessionUseCase,
            ExchangeAuthCodeUseCase exchangeAuthCodeUseCase,
            ObjectProvider<Auth0OAuthService> auth0OAuthService
    ) {
        this.getAuthConfigUseCase = getAuthConfigUseCase;
        this.registerUserService = registerUserService;
        this.loginUseCase = loginUseCase;
        this.refreshSessionUseCase = refreshSessionUseCase;
        this.logoutUseCase = logoutUseCase;
        this.logoutAllUseCase = logoutAllUseCase;
        this.getMeUseCase = getMeUseCase;
        this.requestPasswordResetUseCase = requestPasswordResetUseCase;
        this.resetPasswordUseCase = resetPasswordUseCase;
        this.listSessionsUseCase = listSessionsUseCase;
        this.revokeSessionUseCase = revokeSessionUseCase;
        this.exchangeAuthCodeUseCase = exchangeAuthCodeUseCase;
        this.auth0OAuthService = auth0OAuthService;
    }

    @GetMapping("/config")
    public AuthConfigResponse config() {
        AuthConfigResult result = getAuthConfigUseCase.execute();
        return new AuthConfigResponse(
                result.enforce(),
                result.setupRequired(),
                result.providers(),
                result.auth0Enabled(),
                result.auth0Domain(),
                result.auth0ClientId(),
                result.minPasswordLength(),
                result.deploymentMode()
        );
    }

    @PostMapping("/register")
    public AuthTokenResponse register(@Valid @RequestBody RegisterRequest request, HttpServletRequest httpRequest) {
        AuthTokenPair pair = registerUserService.register(new RegisterUserCommand(
                request.email(),
                request.password(),
                request.displayName(),
                request.setupToken(),
                request.deviceInfo(),
                httpRequest.getRemoteAddr(),
                httpRequest.getHeader("User-Agent")
        ));
        if (pair == null) {
            throw new AuthException("Account created. Verify your email before signing in.");
        }
        return toResponse(pair);
    }

    @PostMapping("/login")
    public AuthTokenResponse login(@Valid @RequestBody LoginRequest request, HttpServletRequest httpRequest) {
        AuthTokenPair pair = loginUseCase.execute(new LoginCommand(
                request.email(),
                request.password(),
                request.deviceInfo(),
                httpRequest.getRemoteAddr(),
                httpRequest.getHeader("User-Agent")
        ));
        return toResponse(pair);
    }

    @PostMapping("/refresh")
    public AuthTokenResponse refresh(@Valid @RequestBody RefreshRequest request) {
        AuthTokenPair pair = refreshSessionUseCase.execute(request.refreshToken(), request.deviceInfo());
        return toResponse(pair);
    }

    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@RequestBody(required = false) RefreshRequest request) {
        if (request != null && request.refreshToken() != null) {
            logoutUseCase.execute(request.refreshToken());
        }
        return ResponseEntity.noContent().build();
    }

    @PostMapping("/logout-all")
    public ResponseEntity<Void> logoutAll() {
        logoutAllUseCase.execute();
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/me")
    public UserProfileResult me() {
        return getMeUseCase.execute();
    }

    @PostMapping("/password/forgot")
    public Map<String, String> forgotPassword(@RequestBody Map<String, String> body) {
        requestPasswordResetUseCase.execute(body.get("email"));
        return Map.of("message", "If this email can be used, check your inbox for next steps");
    }

    @PostMapping("/password/reset")
    public ResponseEntity<Void> resetPassword(@RequestBody Map<String, String> body) {
        resetPasswordUseCase.execute(body.get("token"), body.get("password"));
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/sessions")
    public java.util.List<ListSessionsUseCase.SessionView> sessions() {
        return listSessionsUseCase.execute();
    }

    @DeleteMapping("/sessions/{id}")
    public ResponseEntity<Void> revokeSession(@PathVariable String id) {
        revokeSessionUseCase.execute(id);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/auth0/authorize")
    public ResponseEntity<Void> auth0Authorize() {
        Auth0OAuthService service = auth0OAuthService.getIfAvailable();
        if (service == null) {
            return ResponseEntity.notFound().build();
        }
        return ResponseEntity.status(HttpStatus.FOUND)
                .location(URI.create(service.buildAuthorizeUrl()))
                .build();
    }

    @GetMapping("/auth0/callback")
    public ResponseEntity<Void> auth0Callback(@RequestParam String code, @RequestParam String state) {
        Auth0OAuthService service = auth0OAuthService.getIfAvailable();
        if (service == null) {
            return ResponseEntity.notFound().build();
        }
        String redirect = service.handleCallback(code, state);
        return ResponseEntity.status(HttpStatus.FOUND).location(URI.create(redirect)).build();
    }

    @PostMapping("/exchange")
    public AuthTokenResponse exchange(@RequestBody Map<String, String> body) {
        AuthTokenPair pair = exchangeAuthCodeUseCase.execute(body.get("code"), body.getOrDefault("deviceInfo", null));
        return toResponse(pair);
    }

    @ExceptionHandler(AuthException.class)
    public ProblemDetail handleAuth(AuthException ex) {
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.UNAUTHORIZED, ex.getMessage());
        problem.setTitle("Authentication Failed");
        return problem;
    }

    private static AuthTokenResponse toResponse(AuthTokenPair pair) {
        return new AuthTokenResponse(
                pair.accessToken(),
                pair.refreshToken(),
                pair.accessExpiresAt(),
                pair.refreshExpiresAt(),
                pair.userId(),
                pair.tenantId(),
                pair.email(),
                pair.displayName(),
                pair.role() == null ? null : pair.role().name(),
                pair.permissions()
        );
    }
}
