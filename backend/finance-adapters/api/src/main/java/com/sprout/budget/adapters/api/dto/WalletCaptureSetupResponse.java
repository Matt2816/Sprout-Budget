package com.sprout.budget.adapters.api.dto;

public record WalletCaptureSetupResponse(
        String status,
        String message,
        String appName,
        WalletCaptureEndpointHints endpoints,
        WalletCaptureExamplePayload example
) {
    public record WalletCaptureEndpointHints(
            String captureUrl,
            String captureBatchUrl,
            String contentType
    ) {}

    public record WalletCaptureExamplePayload(
            String name,
            String merchant,
            String amount,
            String date,
            String location
    ) {}

    public static WalletCaptureSetupResponse forBaseUrl(String baseUrl) {
        String ingest = baseUrl + "/api/v1/transactions/ingest";
        return new WalletCaptureSetupResponse(
                "ok",
                "Sprout wallet capture is ready. Use the Capture Wallet Transaction App Intent "
                        + "or POST JSON to the wallet capture endpoint. Category is optional — "
                        + "transactions are auto-categorized from merchant when omitted.",
                "Sprout Budget",
                new WalletCaptureEndpointHints(
                        ingest + "/wallet",
                        ingest + "/wallet/batch",
                        "application/json"
                ),
                new WalletCaptureExamplePayload(
                        "American Express",
                        "Starbucks",
                        "5.75",
                        "January 15, 2026 at 3:45:12 PM EST",
                        "123 Main St"
                )
        );
    }
}
