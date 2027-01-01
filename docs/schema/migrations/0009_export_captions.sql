-- Captions burned into an export (ADR-125, decision 6). Captions are not part of a cut:
-- they are derived from the transcript when an export is requested. What was drawn onto
-- the delivered video is captured here with the export, beside export_segment, so it can
-- be read again after the transcript or the cut has changed.
--
-- An export without burned-in captions has NULL in both new columns and no row in
-- export_caption. That is every export made before this version, and its stored row
-- reads exactly as before. render_plan_hash does not cover captions: they do not change
-- the cut, its plan or its approval.
--
-- caption_position is where the captions sit (bottom, middle or top);
-- caption_style_version is the version of the one built-in style they were drawn in.
-- The store writes both or neither.
ALTER TABLE export_record ADD COLUMN caption_position TEXT
    CHECK (caption_position IS NULL OR caption_position IN ('bottom', 'middle', 'top'));
ALTER TABLE export_record ADD COLUMN caption_style_version INTEGER
    CHECK (caption_style_version IS NULL OR caption_style_version >= 1);

-- One row per caption, in order, in output (played) time: the time of the exported video.
CREATE TABLE export_caption (
    export_record_id TEXT NOT NULL,
    ordinal INTEGER NOT NULL CHECK (ordinal >= 0),
    start_us INTEGER NOT NULL CHECK (start_us >= 0),
    end_us INTEGER NOT NULL CHECK (end_us > start_us),
    caption_text TEXT NOT NULL CHECK (length(caption_text) > 0),
    needs_review INTEGER NOT NULL DEFAULT 0 CHECK (needs_review IN (0, 1)),
    PRIMARY KEY (export_record_id, ordinal),
    FOREIGN KEY (export_record_id) REFERENCES export_record(id) ON DELETE CASCADE
) WITHOUT ROWID;

UPDATE database_schema_version SET version = 9, migration_id = '0009_export_captions',
    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now') WHERE singleton_id = 1;
INSERT INTO schema_migration (version, migration_id, checksum, applied_at)
VALUES (9, '0009_export_captions', 'documentation-defined', strftime('%Y-%m-%dT%H:%M:%fZ', 'now'));
