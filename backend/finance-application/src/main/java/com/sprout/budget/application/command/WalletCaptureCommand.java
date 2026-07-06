package com.sprout.budget.application.command;

/**
 * Wallet transaction capture from the Sprout App Intent / Capture Wallet Transaction action.
 * Category fields are optional — when omitted, merchant rules auto-categorize the transaction.
 */
public record WalletCaptureCommand(
        String name,
        String merchant,
        String amount,
        String date,
        String location,
        String categoryId,
        String categoryName
) {}
