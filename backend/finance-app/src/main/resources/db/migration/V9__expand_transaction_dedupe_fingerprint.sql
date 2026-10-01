-- External-ID fingerprints are prefixed with "ext:" to keep their namespace
-- separate from content-based SHA-256 fingerprints (64 hex characters).
ALTER TABLE transactions
    ALTER COLUMN dedupe_fingerprint TYPE VARCHAR(68);
