\set ON_ERROR_STOP on
SET client_min_messages = warning;
SET TIME ZONE 'UTC';
SET search_path TO public;

DROP TABLE IF EXISTS head_coach_version, contract_version, player_version,
                     named_period, coach, player, club, tx_registry CASCADE;
DROP FUNCTION IF EXISTS begin_change(text, text, text), current_tx(),
                        sim_now(), tt_end(), vt_end() CASCADE;

CREATE FUNCTION vt_end() RETURNS date LANGUAGE sql IMMUTABLE
AS $$ SELECT DATE '9999-12-31' $$;

CREATE FUNCTION tt_end() RETURNS timestamp LANGUAGE sql IMMUTABLE
AS $$ SELECT TIMESTAMP '9999-12-31 23:59:59.999999' $$;

CREATE FUNCTION sim_now() RETURNS timestamp LANGUAGE sql STABLE
AS $$ SELECT COALESCE(NULLIF(current_setting('app.sim_now', true), '')::timestamp,
                      (current_timestamp AT TIME ZONE 'UTC')) $$;

CREATE TABLE tx_registry (
    tx_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    tx_time     TIMESTAMP(6) NOT NULL,
    author      TEXT NOT NULL,
    reason      TEXT NOT NULL,
    change_type TEXT NOT NULL DEFAULT 'change'
                CHECK (change_type IN ('load', 'change', 'correction', 'retraction'))
);

CREATE FUNCTION current_tx() RETURNS bigint LANGUAGE sql STABLE
AS $$ SELECT max(tx_id) FROM tx_registry $$;

-- Opens a new logical change stamped with the simulated clock; returns its tx_id.
CREATE FUNCTION begin_change(p_author text, p_reason text, p_type text DEFAULT 'change')
RETURNS bigint LANGUAGE sql
AS $$ INSERT INTO tx_registry (tx_time, author, reason, change_type)
      VALUES (sim_now(), p_author, p_reason, p_type)
      RETURNING tx_id $$;


CREATE TABLE club (
    club_id      INT PRIMARY KEY,
    name         TEXT NOT NULL UNIQUE,
    city         TEXT NOT NULL,
    founded_year INT  NOT NULL CHECK (founded_year BETWEEN 1850 AND 2026)
);

CREATE TABLE player (
    player_id   INT PRIMARY KEY,
    full_name   TEXT NOT NULL,
    birth_date  DATE NOT NULL,
    nationality TEXT NOT NULL
);

CREATE TABLE coach (
    coach_id   INT PRIMARY KEY,
    full_name  TEXT NOT NULL,
    birth_date DATE NOT NULL
);

CREATE TABLE named_period (
    period_name  TEXT PRIMARY KEY,
    period_start DATE NOT NULL,
    period_end   DATE NOT NULL,
    CHECK (period_start < period_end)
);


CREATE TABLE player_version (
    version_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    player_id        INT NOT NULL REFERENCES player (player_id),
    market_value_eur NUMERIC(12,2) NOT NULL CHECK (market_value_eur >= 0),
    valid_from       DATE NOT NULL,
    valid_to         DATE NOT NULL DEFAULT '9999-12-31',
    tx_from          TIMESTAMP(6) NOT NULL DEFAULT sim_now(),
    tx_to            TIMESTAMP(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id            BIGINT NOT NULL DEFAULT current_tx() REFERENCES tx_registry (tx_id),
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);

CREATE TABLE contract_version (
    version_id    BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    player_id     INT NOT NULL REFERENCES player (player_id),
    club_id       INT NOT NULL REFERENCES club (club_id),
    contract_type TEXT NOT NULL CHECK (contract_type IN ('permanent', 'loan')),
    salary_eur    NUMERIC(12,2) NOT NULL CHECK (salary_eur > 0),
    valid_from    DATE NOT NULL,
    valid_to      DATE NOT NULL DEFAULT '9999-12-31',
    tx_from       TIMESTAMP(6) NOT NULL DEFAULT sim_now(),
    tx_to         TIMESTAMP(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id         BIGINT NOT NULL DEFAULT current_tx() REFERENCES tx_registry (tx_id),
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);

CREATE TABLE head_coach_version (
    version_id  BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    club_id     INT NOT NULL REFERENCES club (club_id),
    coach_id    INT NOT NULL REFERENCES coach (coach_id),
    appointment TEXT NOT NULL DEFAULT 'permanent' CHECK (appointment IN ('permanent', 'interim')),
    valid_from  DATE NOT NULL,
    valid_to    DATE NOT NULL DEFAULT '9999-12-31',
    tx_from     TIMESTAMP(6) NOT NULL DEFAULT sim_now(),
    tx_to       TIMESTAMP(6) NOT NULL DEFAULT '9999-12-31 23:59:59.999999',
    tx_id       BIGINT NOT NULL DEFAULT current_tx() REFERENCES tx_registry (tx_id),
    CHECK (valid_from < valid_to),
    CHECK (tx_from < tx_to)
);

CREATE INDEX ix_contract_asof    ON contract_version   (player_id, tx_to, valid_from);
CREATE INDEX ix_player_ver_asof  ON player_version     (player_id, tx_to, valid_from);
CREATE INDEX ix_head_coach_asof  ON head_coach_version (club_id,   tx_to, valid_from);

-- Publication for the Debezium source connector (step 2). Created here by the table
-- owner (postgres), because CREATE PUBLICATION ... FOR TABLE requires table ownership;
-- the connector uses it with publication.autocreate.mode=disabled.
CREATE PUBLICATION a1_pub FOR TABLE
    tx_registry,
    club,
    player,
    coach,
    named_period,
    player_version,
    contract_version,
    head_coach_version;
