-- Runs once, on first start of the PostgreSQL container, connected to database `football`.
-- CDC role for Debezium (PostgreSQL as the source, step 2).
--
-- REPLICATION  : required to read the logical replication stream (pgoutput).
-- LOGIN         : the connector connects as this role.
-- SELECT         : Debezium reads each captured table during the initial snapshot;
--                  default privileges cover the tables 10_schema.sql creates afterwards.

CREATE ROLE debezium WITH LOGIN REPLICATION PASSWORD 'dbz';

GRANT USAGE ON SCHEMA public TO debezium;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO debezium;
