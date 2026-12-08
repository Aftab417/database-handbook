# 13 — Transactions (TCL)

A **transaction** is a group of statements that succeed or fail **as one unit**. Chapter 03 introduced the family — **TCL**, Transaction Control Language — and its classic motivation: a bank transfer is *two* `UPDATE`s (debit one account, credit the other). If the server dies between them, money vanishes. Wrapped in a transaction, the database guarantees **either both happen, or neither does**.

## ACID in plain words

Every serious database promises transactions four properties:

| Property | Plain words |
|----------|-------------|
| **A**tomicity | all or nothing — a half-finished transaction is rolled back as if it never ran |
| **C**onsistency | rules survive — constraints (PK, FK, CHECK) hold before *and* after, never "mid-broken" |
| **I**solation | transactions don't see each other's unfinished work — concurrent transfers behave as if run one at a time |
| **D**urability | once committed, it's on disk — a crash one second later loses nothing |

In MySQL these guarantees come from the **InnoDB** storage engine — the default in MySQL 8, so you have them unless someone deliberately chose otherwise.

## The three commands

```sql
START TRANSACTION;   -- open the unit of work (BEGIN is a synonym)
-- ... any number of DML statements ...
COMMIT;              -- make everything since the start permanent
-- or
ROLLBACK;            -- undo everything since the start
```

Between `START TRANSACTION` and `COMMIT`, your changes are real *to you* — your own `SELECT`s see them — but invisible to other connections and still fully undoable.

## The worked example — a bank transfer

```sql
CREATE TABLE accounts (
    account_id INT PRIMARY KEY,
    holder VARCHAR(50) NOT NULL,
    balance DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts VALUES (1, 'Aftab', 1000.00), (2, 'Ali', 500.00);
```

Move 200 from Aftab to Ali:

```sql
START TRANSACTION;

UPDATE accounts SET balance = balance - 200 WHERE account_id = 1;
UPDATE accounts SET balance = balance + 200 WHERE account_id = 2;

COMMIT;
```

| account_id | holder | balance |
|------------|--------|---------|
| 1 | Aftab | 800.00 |
| 2 | Ali | 700.00 |

Now the failure path — start a withdrawal, then change your mind:

```sql
START TRANSACTION;
UPDATE accounts SET balance = balance - 500 WHERE account_id = 1;
SELECT balance FROM accounts WHERE account_id = 1;   -- 300.00, but only in here
ROLLBACK;
SELECT balance FROM accounts WHERE account_id = 1;   -- 800.00 — nothing happened
```

In application code the pattern is always: run the statements, `COMMIT` if all succeeded, `ROLLBACK` in the error handler. (The ORM session's `commit()`/`rollback()` in chapter 16 is exactly this, automated.)

## SAVEPOINT — partial rollback

A **savepoint** is a named marker *inside* a transaction. `ROLLBACK TO` a savepoint undoes only what came after it, keeping the earlier work pending:

```sql
START TRANSACTION;

UPDATE accounts SET balance = balance - 100 WHERE account_id = 1;
SAVEPOINT after_debit;

UPDATE accounts SET balance = balance + 100 WHERE account_id = 2;
ROLLBACK TO after_debit;    -- credit undone; debit still pending

COMMIT;                     -- only the debit becomes permanent
```

Useful when one transaction processes many items (say, a batch of payments) and a single bad item should be skipped, not sink the whole batch. Note `ROLLBACK TO` does **not** end the transaction — you still need a final `COMMIT` or `ROLLBACK`.

## Autocommit — MySQL's default mode

If transactions are so important, why did chapters 05–12 work without them? Because MySQL runs with **autocommit ON** by default: every single statement is silently wrapped in its own tiny transaction and committed immediately.

```sql
SELECT @@autocommit;   -- 1 = ON
SET autocommit = 0;    -- OFF for this session: statements pile up until YOU commit
SET autocommit = 1;    -- back to the default
```

Three consequences worth engraving:

- With autocommit on, `ROLLBACK` after a plain `DELETE` does **nothing** — the delete already committed. This is why a dropped `WHERE` clause (chapter 05's horror story) is unrecoverable.
- `START TRANSACTION` temporarily suspends autocommit until you `COMMIT`/`ROLLBACK` — no need to toggle the setting for one transfer.
- With `autocommit = 0`, forgetting to `COMMIT` means your changes evaporate when the session closes — and meanwhile your uncommitted rows can hold locks that block other connections.

## DDL breaks out of transactions

Transactions protect **DML** (`INSERT`, `UPDATE`, `DELETE`). **DDL** statements — `CREATE`, `ALTER`, `DROP`, and also `TRUNCATE` — cause an **implicit commit**: they end any open transaction on the spot and cannot be rolled back. This is the deep reason chapter 03 called `TRUNCATE` more dangerous than `DELETE`: a `DELETE` inside a transaction is retractable; a `TRUNCATE` never is.

## Common pitfalls

- **Assuming `ROLLBACK` can undo committed work.** It only undoes the *current, open* transaction. After `COMMIT` (or autocommit), the only way back is a backup.
- **Forgetting autocommit is ON.** Typing `ROLLBACK` after an accidental `DELETE` and watching nothing come back is a rite of passage — do it once on a scratch table, on purpose.
- **Mixing DDL into a transaction.** An innocent `ALTER TABLE` mid-transaction commits everything before it, silently.
- **Long-running transactions.** Rows you have updated stay locked until you finish; an open transaction forgotten over lunch can freeze every colleague's queries. Keep transactions short and commit promptly.
- **Expecting `ROLLBACK TO savepoint` to end the transaction.** It doesn't — the transaction is still open until a real `COMMIT`/`ROLLBACK`.

## Try it

1. Build the `accounts` table and run the transfer with `COMMIT`; verify both balances.
2. Repeat with `ROLLBACK` instead and verify nothing changed.
3. Run a `DELETE` *without* a transaction, then try `ROLLBACK` — confirm the row is gone for good (autocommit in action).
4. Reproduce the savepoint batch: debit, savepoint, credit, `ROLLBACK TO`, `COMMIT` — predict both balances before the final `SELECT`.
5. Open a transaction, `UPDATE` a row, and *without committing* open a second connection (new Workbench tab) and `SELECT` that row — you are watching isolation. Commit in the first tab and re-run the `SELECT`.
