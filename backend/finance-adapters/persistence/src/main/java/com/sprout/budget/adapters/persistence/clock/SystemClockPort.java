package com.sprout.budget.adapters.persistence.clock;

import com.sprout.budget.application.port.ClockPort;
import org.springframework.stereotype.Component;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;

@Component
public class SystemClockPort implements ClockPort {

    private final Clock clock;

    public SystemClockPort() {
        this(Clock.systemDefaultZone());
    }

    SystemClockPort(Clock clock) {
        this.clock = clock;
    }

    @Override
    public LocalDate today() {
        return LocalDate.now(clock);
    }

    @Override
    public Instant now() {
        return Instant.now(clock);
    }
}
