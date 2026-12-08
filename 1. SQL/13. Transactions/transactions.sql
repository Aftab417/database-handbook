--------------------------------  TRANSACTIONS (TCL)  ----------------------------------
--  A transaction is a group of statements that succeed or fail AS ONE UNIT.
--  Commands: START TRANSACTION, COMMIT, ROLLBACK, SAVEPOINT.


CREATE DATABASE IF NOT EXISTS bank;

USE bank;


DROP TABLE IF EXISTS accounts;

CREATE TABLE accounts (
    account_id INT PRIMARY KEY,
    holder VARCHAR(50) NOT NULL,
    balance DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts(account_id, holder, balance)
VALUES
(1, 'Aftab', 1000.00),
(2, 'Ali', 500.00);




--------------------------------  Autocommit  ----------------------------------
--  MySQL default: every single statement commits itself immediately.

SELECT @@autocommit;      -- 1 = ON (the default)

-- SET autocommit = 0;    -- turn OFF for this session (now YOU must COMMIT)
-- SET autocommit = 1;    -- back to the default




--------------------------------  START TRANSACTION + COMMIT  ----------------------------------
--  Bank transfer: move 200 from Aftab to Ali — BOTH updates or NEITHER.

START TRANSACTION;

UPDATE accounts SET balance = balance - 200 WHERE account_id = 1;
UPDATE accounts SET balance = balance + 200 WHERE account_id = 2;

COMMIT;                   -- both changes become permanent together

SELECT * FROM accounts;   -- Aftab 800.00, Ali 700.00




--------------------------------  ROLLBACK  ----------------------------------
--  Undo everything since START TRANSACTION.

START TRANSACTION;

UPDATE accounts SET balance = balance - 500 WHERE account_id = 1;

SELECT * FROM accounts;   -- inside the transaction: Aftab 300.00

ROLLBACK;                 -- changed your mind / something failed

SELECT * FROM accounts;   -- back to Aftab 800.00 — nothing happened




--------------------------------  SAVEPOINT  ----------------------------------
--  A named marker INSIDE a transaction; roll back to it without losing everything.

START TRANSACTION;

UPDATE accounts SET balance = balance - 100 WHERE account_id = 1;
SAVEPOINT after_debit;

UPDATE accounts SET balance = balance + 100 WHERE account_id = 2;
ROLLBACK TO after_debit;  -- undo only the credit; the debit is still pending

COMMIT;                   -- Aftab 700.00, Ali 700.00 (only the debit committed)

SELECT * FROM accounts;




--------------------------------  DDL cannot be rolled back  ----------------------------------
--  CREATE / ALTER / DROP / TRUNCATE cause an IMPLICIT COMMIT:
--  they end any open transaction and cannot be undone.

-- START TRANSACTION;
-- DELETE FROM accounts;      -- could still be rolled back...
-- TRUNCATE TABLE accounts;   -- ...but this commits everything, instantly and forever
