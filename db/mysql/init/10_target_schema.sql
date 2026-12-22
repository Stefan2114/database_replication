USE target;

CREATE TABLE tx_registry (
    tx_id       BIGINT      NOT NULL PRIMARY KEY,
    tx_time     DATETIME(6) NOT NULL,
    author      VARCHAR(255) NOT NULL,
    reason      TEXT NOT NULL,
    change_type VARCHAR(20) NOT NULL DEFAULT 'change'
                CHECK (change_type IN ('load', 'change', 'correction', 'retraction'))
);

CREATE TABLE club (
    club_id      INT          NOT NULL PRIMARY KEY,
    name         VARCHAR(255) NOT NULL UNIQUE,
    city         VARCHAR(255) NOT NULL,
    founded_year INT          NOT NULL CHECK (founded_year BETWEEN 1850 AND 2026)
);

CREATE TABLE player (
    player_id   INT          NOT NULL PRIMARY KEY,
    full_name   VARCHAR(255) NOT NULL,
    birth_date  DATE         NOT NULL,
    nationality VARCHAR(20)  NOT NULL
);

CREATE TABLE coach (
    coach_id   INT          NOT NULL PRIMARY KEY,
    full_name  VARCHAR(255) NOT NULL,
    birth_date DATE         NOT NULL
);

CREATE TABLE named_period (
    period_name  VARCHAR(255) NOT NULL PRIMARY KEY,
    period_start DATE         NOT NULL,
    period_end   DATE         NOT NULL,
    CHECK (period_start < period_end)
);

CREATE TABLE player_version (
    version_id       BIGINT      NOT NULL PRIMARY KEY,
    player_id        INT         NOT NULL,
    market_value_eur DECIMAL(12,2) NOT NULL CHECK (market_value_eur >= 0),
    valid_from       DATE        NOT NULL,
    valid_to         DATE        NOT NULL DEFAULT '9999-12-31',
    tx_from          DATETIME(6) NOT NULL,
    tx_to            DATETIME(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id            BIGINT      NOT NULL,
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);

CREATE TABLE contract_version (
    version_id    BIGINT        NOT NULL PRIMARY KEY,
    player_id     INT           NOT NULL,
    club_id       INT           NOT NULL,
    contract_type VARCHAR(20)   NOT NULL CHECK (contract_type IN ('permanent', 'loan')),
    salary_eur    DECIMAL(12,2) NOT NULL CHECK (salary_eur > 0),
    valid_from    DATE          NOT NULL,
    valid_to      DATE          NOT NULL DEFAULT '9999-12-31',
    tx_from       DATETIME(6)   NOT NULL,
    tx_to         DATETIME(6)   NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id         BIGINT        NOT NULL,
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);

CREATE TABLE head_coach_version (
    version_id  BIGINT      NOT NULL PRIMARY KEY,
    club_id     INT         NOT NULL,
    coach_id    INT         NOT NULL,
    appointment VARCHAR(20) NOT NULL DEFAULT 'permanent'
                CHECK (appointment IN ('permanent', 'interim')),
    valid_from  DATE        NOT NULL,
    valid_to    DATE        NOT NULL DEFAULT '9999-12-31',
    tx_from     DATETIME(6) NOT NULL,
    tx_to       DATETIME(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id       BIGINT      NOT NULL,
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);

CREATE INDEX ix_contract_asof    ON contract_version (player_id, tx_to, valid_from);
CREATE INDEX ix_player_ver_asof  ON player_version (player_id, tx_to, valid_from);
CREATE INDEX ix_head_coach_asof  ON head_coach_version (club_id, tx_to, valid_from);

CREATE TABLE latency_probe (
    id      INT         NOT NULL PRIMARY KEY,
    sent    DATETIME(6) NOT NULL,
    arrived DATETIME(6) NOT NULL DEFAULT (UTC_TIMESTAMP(6))
);
