-- Runs once, on first start of the PostgreSQL container, connected to database `university`.
-- CDC role for Debezium (PostgreSQL as the source, step 2).
--
-- REPLICATION  : required to read the logical replication stream (pgoutput).
-- LOGIN         : the connector connects as this role.
-- CREATE on DB  : lets the connector create its own publication.
--
-- SELECT on the captured tables is granted at the end of 10_schema.sql, after the
-- football schema and its tables exist (10_schema.sql drops and recreates the schema,
-- so grants must be applied there, not here).

CREATE ROLE debezium WITH LOGIN REPLICATION PASSWORD 'dbz';

GRANT CREATE ON DATABASE university TO debezium;
