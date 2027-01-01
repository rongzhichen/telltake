-- Playback speed as part of a cut (ADR-123). Speeds are integers in thousandths:
-- 1000 is 1x. A cut has one overall speed and any number of fast-forward spans, each
-- a stretch of source footage. A span applies to whatever part of it the cut keeps,
-- so it stays when its footage is removed and is still there when it is restored.
-- Every cut saved before this version has speed 1000 and no spans, which keeps its
-- duration and plan hash exactly as they were.
--
-- Only a Creator Cut can have a speed: the AI Rough Cut never sets one. The exact
-- speeds the app offers are checked by the store; the schema holds the outer limits
-- (no slow motion, at most 2x overall, a fast-forward of 2x to 16x in whole multiples).
ALTER TABLE cut_variant ADD COLUMN speed_thousandths INTEGER NOT NULL DEFAULT 1000
    CHECK (speed_thousandths BETWEEN 1000 AND 2000 AND (speed_thousandths = 1000 OR variant_kind = 'creator'));

CREATE TABLE cut_speed_span (
    cut_variant_id TEXT NOT NULL,
    source_clip_id TEXT NOT NULL,
    source_start_us INTEGER NOT NULL CHECK (source_start_us >= 0),
    source_end_us INTEGER NOT NULL CHECK (source_end_us > source_start_us),
    speed_thousandths INTEGER NOT NULL CHECK (speed_thousandths BETWEEN 2000 AND 16000 AND speed_thousandths % 1000 = 0),
    PRIMARY KEY (cut_variant_id, source_clip_id, source_start_us),
    FOREIGN KEY (cut_variant_id) REFERENCES cut_variant(id) ON DELETE CASCADE,
    FOREIGN KEY (source_clip_id) REFERENCES source_clip(id) ON DELETE RESTRICT
) WITHOUT ROWID;

CREATE TRIGGER cut_speed_span_creator_only
BEFORE INSERT ON cut_speed_span
WHEN (SELECT variant_kind FROM cut_variant WHERE id = NEW.cut_variant_id) IS NOT 'creator'
BEGIN
    SELECT RAISE(ABORT, 'only a Creator Cut can have speed spans');
END;

-- The speed an export was requested with, captured beside export_segment so the
-- render does not depend on later edits of the cut. render_plan_hash covers it.
ALTER TABLE export_record ADD COLUMN speed_thousandths INTEGER NOT NULL DEFAULT 1000
    CHECK (speed_thousandths BETWEEN 1000 AND 2000);

CREATE TABLE export_speed_span (
    export_record_id TEXT NOT NULL,
    source_clip_id TEXT NOT NULL,
    source_start_us INTEGER NOT NULL CHECK (source_start_us >= 0),
    source_end_us INTEGER NOT NULL CHECK (source_end_us > source_start_us),
    speed_thousandths INTEGER NOT NULL CHECK (speed_thousandths BETWEEN 2000 AND 16000 AND speed_thousandths % 1000 = 0),
    PRIMARY KEY (export_record_id, source_clip_id, source_start_us),
    FOREIGN KEY (export_record_id) REFERENCES export_record(id) ON DELETE CASCADE,
    FOREIGN KEY (source_clip_id) REFERENCES source_clip(id) ON DELETE RESTRICT
) WITHOUT ROWID;

UPDATE database_schema_version SET version = 8, migration_id = '0008_playback_speed',
    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now') WHERE singleton_id = 1;
INSERT INTO schema_migration (version, migration_id, checksum, applied_at)
VALUES (8, '0008_playback_speed', 'documentation-defined', strftime('%Y-%m-%dT%H:%M:%fZ', 'now'));
