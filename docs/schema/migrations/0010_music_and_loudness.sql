-- Music and loudness as part of a cut (ADR-127). A cut can have one background music
-- track that is turned down under speech, and it can have every clip's voice brought to
-- one loudness. Both are a layer on the cut, like speed: they never change which footage
-- is kept.
--
-- Nothing is added to an existing table. A cut without music and without levelling has
-- no row in cut_sound, and an export of such a cut has no row in export_sound. That is
-- every cut and every export saved before this version: their rows, durations and plan
-- hashes are exactly what they were.

-- A music file the project refers to. Like a source clip, the project keeps the file's
-- name, fingerprint and length and never a copy of the file. This row never changes.
CREATE TABLE music_track (
    id TEXT NOT NULL PRIMARY KEY,
    project_id TEXT NOT NULL,
    original_filename TEXT NOT NULL,
    content_fingerprint TEXT NOT NULL CHECK (length(content_fingerprint) > 0),
    fingerprint_algorithm TEXT NOT NULL CHECK (length(fingerprint_algorithm) > 0),
    file_size_bytes INTEGER CHECK (file_size_bytes IS NULL OR file_size_bytes >= 0),
    duration_us INTEGER NOT NULL CHECK (duration_us > 0),
    added_at TEXT NOT NULL,
    FOREIGN KEY (project_id) REFERENCES project(id) ON DELETE CASCADE,
    UNIQUE (project_id, content_fingerprint, fingerprint_algorithm)
) WITHOUT ROWID;

-- Where the music file was last found and whether it is there. This changes when the
-- file goes missing or is found again; the track's identity does not.
CREATE TABLE music_track_location (
    music_track_id TEXT NOT NULL PRIMARY KEY,
    local_path_hint TEXT,
    availability_status TEXT NOT NULL CHECK (availability_status IN ('available', 'missing', 'unvalidated')),
    last_checked_at TEXT,
    updated_at TEXT NOT NULL,
    CHECK (availability_status <> 'available' OR local_path_hint IS NOT NULL),
    FOREIGN KEY (music_track_id) REFERENCES music_track(id) ON DELETE CASCADE
) WITHOUT ROWID;

-- The sound options of a cut. A row exists only while at least one option is set.
-- music_level_db is the creator's one music level in whole decibels (0 is the default);
-- it means something only with music. The levels the app offers are checked by the
-- store; the schema holds the outer limits.
CREATE TABLE cut_sound (
    cut_variant_id TEXT NOT NULL PRIMARY KEY,
    music_track_id TEXT,
    music_level_db INTEGER NOT NULL DEFAULT 0 CHECK (music_level_db BETWEEN -24 AND 12),
    levels_voice INTEGER NOT NULL DEFAULT 0 CHECK (levels_voice IN (0, 1)),
    CHECK (music_track_id IS NOT NULL OR levels_voice = 1),
    CHECK (music_track_id IS NOT NULL OR music_level_db = 0),
    FOREIGN KEY (cut_variant_id) REFERENCES cut_variant(id) ON DELETE CASCADE,
    FOREIGN KEY (music_track_id) REFERENCES music_track(id) ON DELETE RESTRICT
) WITHOUT ROWID;

-- Only a Creator Cut can have sound options: the AI Rough Cut never sets them.
CREATE TRIGGER cut_sound_creator_only
BEFORE INSERT ON cut_sound
WHEN (SELECT variant_kind FROM cut_variant WHERE id = NEW.cut_variant_id) IS NOT 'creator'
BEGIN
    SELECT RAISE(ABORT, 'only a Creator Cut can have sound options');
END;

-- The sound options an export was requested with, captured beside export_segment so the
-- render does not depend on later edits of the cut. render_plan_hash covers them.
CREATE TABLE export_sound (
    export_record_id TEXT NOT NULL PRIMARY KEY,
    music_track_id TEXT,
    music_level_db INTEGER NOT NULL DEFAULT 0 CHECK (music_level_db BETWEEN -24 AND 12),
    levels_voice INTEGER NOT NULL DEFAULT 0 CHECK (levels_voice IN (0, 1)),
    CHECK (music_track_id IS NOT NULL OR levels_voice = 1),
    CHECK (music_track_id IS NOT NULL OR music_level_db = 0),
    FOREIGN KEY (export_record_id) REFERENCES export_record(id) ON DELETE CASCADE,
    FOREIGN KEY (music_track_id) REFERENCES music_track(id) ON DELETE RESTRICT
) WITHOUT ROWID;

-- The measured loudness and peak of one clip's speech. Measuring reads the whole clip,
-- so the result is kept. The key says what was measured: the clip, the fingerprint of
-- the file that was read, the speech ranges that were counted (as a hash of them), and
-- the version of the measuring method. When any of them differs, there is no row and the
-- clip is measured again.
--
-- loudness_thousandths is the programme loudness in thousandths of a LUFS (-16000 is
-- -16 LUFS), NULL when the clip has too little speech to measure. peak_sample is the
-- largest 16-bit sample of the whole clip's sound, as a magnitude.
CREATE TABLE clip_loudness (
    source_clip_id TEXT NOT NULL,
    source_fingerprint TEXT NOT NULL,
    fingerprint_algorithm TEXT NOT NULL,
    speech_ranges_hash TEXT NOT NULL,
    method_version INTEGER NOT NULL CHECK (method_version >= 1),
    loudness_thousandths INTEGER CHECK (loudness_thousandths IS NULL OR loudness_thousandths BETWEEN -200000 AND 100000),
    peak_sample INTEGER NOT NULL CHECK (peak_sample BETWEEN 0 AND 32768),
    measured_at TEXT NOT NULL,
    PRIMARY KEY (source_clip_id, source_fingerprint, fingerprint_algorithm, speech_ranges_hash, method_version),
    FOREIGN KEY (source_clip_id) REFERENCES source_clip(id) ON DELETE CASCADE
) WITHOUT ROWID;

-- The measured loudness and peak of a whole music file, read at the sample rate and
-- channel count of the clips it is mixed with. A music_track row is one file's
-- fingerprint and never changes, so the track is the key for the file.
CREATE TABLE music_loudness (
    music_track_id TEXT NOT NULL,
    sample_rate_hz INTEGER NOT NULL CHECK (sample_rate_hz > 0),
    channel_count INTEGER NOT NULL CHECK (channel_count > 0),
    method_version INTEGER NOT NULL CHECK (method_version >= 1),
    loudness_thousandths INTEGER CHECK (loudness_thousandths IS NULL OR loudness_thousandths BETWEEN -200000 AND 100000),
    peak_sample INTEGER NOT NULL CHECK (peak_sample BETWEEN 0 AND 32768),
    measured_at TEXT NOT NULL,
    PRIMARY KEY (music_track_id, sample_rate_hz, channel_count, method_version),
    FOREIGN KEY (music_track_id) REFERENCES music_track(id) ON DELETE CASCADE
) WITHOUT ROWID;

UPDATE database_schema_version SET version = 10, migration_id = '0010_music_and_loudness',
    updated_at = strftime('%Y-%m-%dT%H:%M:%fZ', 'now') WHERE singleton_id = 1;
INSERT INTO schema_migration (version, migration_id, checksum, applied_at)
VALUES (10, '0010_music_and_loudness', 'documentation-defined', strftime('%Y-%m-%dT%H:%M:%fZ', 'now'));
