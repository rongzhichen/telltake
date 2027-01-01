-- Independent corpus registry, not a project-package migration.
PRAGMA user_version = 1;
CREATE TABLE dataset_registry (
    singleton INTEGER PRIMARY KEY CHECK(singleton = 1),
    storage_identity TEXT NOT NULL
);
CREATE TABLE dataset_item (
    id TEXT PRIMARY KEY NOT NULL,
    creator_identity TEXT NOT NULL,
    source_identity TEXT NOT NULL UNIQUE
);
CREATE TABLE dataset_consent (
    id TEXT PRIMARY KEY NOT NULL,
    item_id TEXT NOT NULL REFERENCES dataset_item(id),
    purpose TEXT NOT NULL CHECK(purpose IN ('evaluation', 'improvement')),
    evidence_reference TEXT NOT NULL,
    granted_at TEXT NOT NULL,
    revoked_at TEXT,
    UNIQUE(item_id, purpose)
);
CREATE TABLE dataset_admission (
    item_id TEXT NOT NULL REFERENCES dataset_item(id),
    purpose TEXT NOT NULL CHECK(purpose IN ('evaluation', 'improvement')),
    split TEXT NOT NULL CHECK(split IN ('development', 'heldOut')),
    consent_id TEXT NOT NULL REFERENCES dataset_consent(id),
    PRIMARY KEY(item_id, purpose),
    CHECK(split != 'heldOut' OR purpose = 'evaluation')
);
CREATE TABLE dataset_artifact (
    id TEXT PRIMARY KEY NOT NULL,
    item_id TEXT NOT NULL,
    purpose TEXT NOT NULL,
    parent_id TEXT REFERENCES dataset_artifact(id),
    state TEXT NOT NULL CHECK(state IN ('pending', 'ready', 'deleted')),
    FOREIGN KEY(item_id, purpose) REFERENCES dataset_admission(item_id, purpose)
);
CREATE TABLE dataset_deletion (
    artifact_id TEXT PRIMARY KEY NOT NULL REFERENCES dataset_artifact(id),
    state TEXT NOT NULL CHECK(state IN ('pending', 'complete', 'failed')),
    error_code TEXT,
    updated_at TEXT NOT NULL
);
CREATE TABLE dataset_deletion_event (
    ordinal INTEGER PRIMARY KEY AUTOINCREMENT,
    artifact_id TEXT NOT NULL REFERENCES dataset_artifact(id),
    state TEXT NOT NULL CHECK(state IN ('complete', 'failed')),
    error_code TEXT,
    occurred_at TEXT NOT NULL
);
CREATE TABLE dataset_annotation (
    artifact_id TEXT PRIMARY KEY NOT NULL REFERENCES dataset_artifact(id),
    item_id TEXT NOT NULL,
    purpose TEXT NOT NULL,
    revision INTEGER NOT NULL CHECK(revision > 0),
    state TEXT NOT NULL CHECK(state IN ('unreviewed', 'verified', 'unresolved')),
    category TEXT CHECK(category IN ('aiError', 'preferredTake', 'stylePreference', 'otherEditorialChange')),
    reviewer_reference TEXT,
    creator_intent_confirmed INTEGER NOT NULL CHECK(creator_intent_confirmed IN (0, 1)),
    UNIQUE(item_id, purpose, revision),
    FOREIGN KEY(item_id, purpose) REFERENCES dataset_admission(item_id, purpose),
    CHECK(state != 'verified' OR (creator_intent_confirmed = 1 AND reviewer_reference IS NOT NULL)),
    CHECK(state = 'unreviewed' OR (category IS NOT NULL AND reviewer_reference IS NOT NULL))
);
CREATE TABLE dataset_manifest (
    id TEXT PRIMARY KEY NOT NULL,
    version INTEGER NOT NULL UNIQUE CHECK(version > 0),
    candidate_reference TEXT NOT NULL,
    created_at TEXT NOT NULL
);
CREATE TABLE dataset_manifest_entry (
    manifest_id TEXT NOT NULL REFERENCES dataset_manifest(id),
    item_id TEXT NOT NULL REFERENCES dataset_item(id),
    ordinal INTEGER NOT NULL CHECK(ordinal >= 0),
    consent_id TEXT NOT NULL REFERENCES dataset_consent(id),
    annotation_id TEXT REFERENCES dataset_annotation(artifact_id),
    PRIMARY KEY(manifest_id, item_id),
    UNIQUE(manifest_id, ordinal)
);
