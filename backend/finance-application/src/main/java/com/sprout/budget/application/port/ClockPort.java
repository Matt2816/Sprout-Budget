package com.sprout.budget.application.port;

import java.time.Instant;
import java.time.LocalDate;

public interface ClockPort {

    LocalDate today();

    Instant now();
}
