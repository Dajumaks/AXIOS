-- Reglas morfológicas iniciales de español para AXIOS.
-- Asociadas a la versión 1.0.0 del léxico.

-- Futuro irregular: vendrán -> venir.
INSERT OR REPLACE INTO spanish_morphology_rules (
    rule_key,
    rule_type,
    match_value,
    infinitive,
    infinitive_ending,
    replacement,
    person,
    grammatical_number,
    tense,
    priority,
    description,
    version_id
) VALUES (
    'venir_future_3p',
    'irregular_form',
    'vendran',
    'venir',
    NULL,
    NULL,
    3,
    'plural',
    'future',
    100,
    'Forma irregular vendrán del infinitivo venir.',
    1
);

-- Pasado regular: enviaron -> enviar.
INSERT OR REPLACE INTO spanish_morphology_rules (
    rule_key,
    rule_type,
    match_value,
    infinitive,
    infinitive_ending,
    replacement,
    person,
    grammatical_number,
    tense,
    priority,
    description,
    version_id
) VALUES (
    'ar_preterite_3p',
    'regular_suffix',
    'aron',
    NULL,
    'ar',
    'ar',
    3,
    'plural',
    'past',
    80,
    'Terminación regular -aron para verbos de la primera conjugación.',
    1
);

-- Futuro perifrástico: van a llegar.
INSERT OR REPLACE INTO spanish_morphology_rules (
    rule_key,
    rule_type,
    match_value,
    infinitive,
    infinitive_ending,
    replacement,
    person,
    grammatical_number,
    tense,
    priority,
    description,
    version_id
) VALUES (
    'periphrastic_future_3p_plural',
    'periphrastic_future',
    'van a',
    NULL,
    NULL,
    NULL,
    3,
    'plural',
    'future',
    90,
    'Construcción de futuro perifrástico con van a + infinitivo.',
    1
);
-- Presente irregular: queremos -> querer.
INSERT OR REPLACE INTO spanish_morphology_rules (
    rule_key,
    rule_type,
    match_value,
    infinitive,
    infinitive_ending,
    replacement,
    person,
    grammatical_number,
    tense,
    priority,
    description,
    version_id
) VALUES (
    'querer_present_1p_plural',
    'irregular_form',
    'queremos',
    'querer',
    NULL,
    NULL,
    1,
    'plural',
    'present',
    100,
    'Forma irregular queremos del infinitivo querer.',
    1
);

-- Presente irregular: enviamos -> enviar.
INSERT OR REPLACE INTO spanish_morphology_rules (
    rule_key,
    rule_type,
    match_value,
    infinitive,
    infinitive_ending,
    replacement,
    person,
    grammatical_number,
    tense,
    priority,
    description,
    version_id
) VALUES (
    'enviar_present_1p_plural',
    'irregular_form',
    'enviamos',
    'enviar',
    NULL,
    NULL,
    1,
    'plural',
    'present',
    100,
    'Forma irregular enviamos del infinitivo enviar.',
    1
);
