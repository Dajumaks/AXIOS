PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS lexicon_versions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    version TEXT NOT NULL UNIQUE,
    description TEXT NOT NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    source TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS lexicon_entries (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    spanish TEXT NOT NULL,
    kethari TEXT,
    ozh TEXT,
    category TEXT NOT NULL,
    notes TEXT,
    version_id INTEGER NOT NULL,
    valid_from TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    valid_until TEXT,
    FOREIGN KEY (version_id) REFERENCES lexicon_versions(id),
    UNIQUE (spanish, kethari, version_id)
);

CREATE TABLE IF NOT EXISTS signals (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    signal_day INTEGER NOT NULL,
    voice TEXT NOT NULL CHECK (voice IN ('Kethari', 'Ozh', 'Desconocida')),
    transcription TEXT NOT NULL,
    decoded_text TEXT,
    received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    source_file TEXT
);

CREATE TABLE IF NOT EXISTS questions (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    original_text TEXT NOT NULL,
    normalized_text TEXT,
    received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    status TEXT NOT NULL DEFAULT 'received'
        CHECK (status IN ('received', 'processed', 'partial', 'rejected', 'error'))
);

CREATE TABLE IF NOT EXISTS corrections (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    question_id INTEGER NOT NULL,
    original_word TEXT NOT NULL,
    corrected_word TEXT NOT NULL,
    distance INTEGER NOT NULL,
    FOREIGN KEY (question_id) REFERENCES questions(id)
);

CREATE TABLE IF NOT EXISTS translations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    question_id INTEGER NOT NULL,
    language TEXT NOT NULL CHECK (language IN ('Kethari', 'Ozh')),
    translated_text TEXT,
    status TEXT NOT NULL
        CHECK (status IN ('generated', 'validated', 'rejected', 'incomplete')),
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (question_id) REFERENCES questions(id)
);

CREATE TABLE IF NOT EXISTS validations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    translation_id INTEGER NOT NULL,
    is_valid INTEGER NOT NULL CHECK (is_valid IN (0, 1)),
    explanation TEXT,
    validated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (translation_id) REFERENCES translations(id)
);

CREATE TABLE IF NOT EXISTS lexicon_changes (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    entry_id INTEGER NOT NULL,
    version_id INTEGER NOT NULL,
    previous_meaning TEXT,
    new_meaning TEXT NOT NULL,
    reason TEXT NOT NULL,
    changed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (entry_id) REFERENCES lexicon_entries(id),
    FOREIGN KEY (version_id) REFERENCES lexicon_versions(id)
);

CREATE TABLE IF NOT EXISTS numerals (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    language TEXT NOT NULL CHECK (language IN ('Kethari', 'Ozh')),
    digit INTEGER NOT NULL CHECK (digit BETWEEN 0 AND 9),
    representation TEXT NOT NULL,
    version_id INTEGER NOT NULL,
    FOREIGN KEY (version_id) REFERENCES lexicon_versions(id),
    UNIQUE (language, digit, version_id)
);

CREATE TABLE IF NOT EXISTS language_rules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    language TEXT NOT NULL CHECK (language IN ('Kethari', 'Ozh')),
    rule_key TEXT NOT NULL,
    rule_value TEXT NOT NULL,
    description TEXT NOT NULL,
    version_id INTEGER NOT NULL,
    FOREIGN KEY (version_id) REFERENCES lexicon_versions(id),
    UNIQUE (language, rule_key, version_id)
);

CREATE TABLE IF NOT EXISTS spanish_morphology_rules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    rule_key TEXT NOT NULL,
    rule_type TEXT NOT NULL CHECK (
        rule_type IN (
            'regular_suffix',
            'irregular_form',
            'periphrastic_future'
        )
    ),
    match_value TEXT NOT NULL,
    infinitive TEXT,
    infinitive_ending TEXT CHECK (
        infinitive_ending IS NULL
        OR infinitive_ending IN ('ar', 'er', 'ir')
    ),
    replacement TEXT,
    person INTEGER CHECK (
        person IS NULL
        OR person BETWEEN 1 AND 3
    ),
    grammatical_number TEXT CHECK (
        grammatical_number IS NULL
        OR grammatical_number IN ('singular', 'plural')
    ),
    tense TEXT CHECK (
        tense IS NULL
        OR tense IN ('present', 'past', 'future')
    ),
    priority INTEGER NOT NULL DEFAULT 0,
    description TEXT NOT NULL,
    version_id INTEGER NOT NULL,
    FOREIGN KEY (version_id) REFERENCES lexicon_versions(id),
    UNIQUE (rule_key, version_id)
);

CREATE INDEX IF NOT EXISTS idx_lexicon_spanish
    ON lexicon_entries(spanish);

CREATE INDEX IF NOT EXISTS idx_lexicon_version
    ON lexicon_entries(version_id);

CREATE INDEX IF NOT EXISTS idx_signals_day
    ON signals(signal_day);

CREATE INDEX IF NOT EXISTS idx_questions_date
    ON questions(received_at);

CREATE INDEX IF NOT EXISTS idx_translations_question
    ON translations(question_id);

CREATE INDEX IF NOT EXISTS idx_spanish_morphology_match
    ON spanish_morphology_rules(match_value);

CREATE INDEX IF NOT EXISTS idx_spanish_morphology_version
    ON spanish_morphology_rules(version_id);
