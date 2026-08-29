package com.sprout.budget.domain.recurring;

import java.util.Objects;
import java.util.UUID;

public record RecurringId(UUID value) {

    public RecurringId {
        Objects.requireNonNull(value, "value");
    }

    public static RecurringId generate() {
        return new RecurringId(UUID.randomUUID());
    }

    public static RecurringId of(UUID value) {
        return new RecurringId(value);
    }

    public static RecurringId parse(String value) {
        return new RecurringId(UUID.fromString(value));
    }
}
