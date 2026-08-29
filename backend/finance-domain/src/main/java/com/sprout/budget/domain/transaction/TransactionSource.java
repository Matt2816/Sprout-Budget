package com.sprout.budget.domain.transaction;

public enum TransactionSource {
    WALLET,
    NOTIFICATION,
    EMAIL,
    IMPORT,
    PLAID,
    MANUAL,
    RECURRING
}
