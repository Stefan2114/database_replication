-- Runs once, on first start of the MySQL container.
-- Replication user for Debezium (least privilege for the MySQL connector).
CREATE USER IF NOT EXISTS 'debezium'@'%' IDENTIFIED BY 'dbz';
GRANT SELECT, RELOAD, SHOW DATABASES, REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'debezium'@'%';

-- Target database for PostgreSQL -> MySQL.
CREATE DATABASE IF NOT EXISTS target;

-- Application and sink user for DBMS2 (keeps root out of scripts).
CREATE USER IF NOT EXISTS 'app'@'%' IDENTIFIED BY 'app';
GRANT ALL PRIVILEGES ON target.* TO 'app'@'%';
FLUSH PRIVILEGES;
