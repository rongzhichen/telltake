-- A cut can be approved without watching all of it (ADR-128, which amends ADR-089).
--
-- Until this version cut_review_state refused an approval unless the same plan had been
-- watched in full: its CHECK demanded approved_plan_hash = previewed_plan_hash. SQLite
-- cannot drop a CHECK, so the table is made again without that part and every row is
-- copied as it is. No saved preview receipt and no saved approval changes.
--
-- What the two hashes mean is unchanged. previewed_plan_hash is written only when the
-- preview has played every part of the plan; approved_plan_hash only by the creator's
-- explicit approval. "This cut was watched in full" is previewed_plan_hash = the cut's
-- plan hash, and it is now a fact of its own, separate from the approval.
CREATE TABLE cut_review_state_v11 (
    cut_variant_id TEXT NOT NULL PRIMARY KEY,
    previewed_plan_hash TEXT,
    approved_plan_hash TEXT,
    approved_at TEXT,
    updated_at TEXT NOT NULL,
    CHECK ((approved_plan_hash IS NULL AND approved_at IS NULL)
        OR (approved_plan_hash IS NOT NULL AND approved_at IS NOT NULL)),
    FOREIGN KEY (cut_variant_id) REFERENCES cut_variant(id) ON DELETE CASCADE
) WITHOUT ROWID;

INSERT INTO cut_review_state_v11 (cut_variant_id, previewed_plan_hash, approved_plan_hash, approved_at, updated_at)
SELECT cut_variant_id, previewed_plan_hash, approved_plan_hash, approved_at, updated_at FROM cut_review_state;

DROP TABLE cut_review_state;
ALTER TABLE cut_review_state_v11 RENAME TO cut_review_state;

-- Each export says whether the cut had been watched in full when the export was
-- requested: 1 when it had, 0 when it was approved without a full viewing. Every export
-- saved before this version was requested under the old rule, which allowed an export
-- only after a full viewing, so 1 is what is true of those rows and is the default. The
-- store writes the column for every new export and never relies on the default.
ALTER TABLE export_record ADD COLUMN watched_in_full INTEGER NOT NULL DEFAULT 1
    CHECK (watched_in_full IN (0, 1));

UPDATE database_schema_version SET version = 11, migration_id = '0011_approval_without_full_viewing',
    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now') WHERE singleton_id = 1;
INSERT INTO schema_migration (version, migration_id, checksum, applied_at)
VALUES (11, '0011_approval_without_full_viewing', 'documentation-defined', strftime('%Y-%m-%dT%H:%M:%fZ', 'now'));
