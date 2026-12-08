# 03 — Types of SQL Commands

SQL statements are grouped into **five families** by what they act on: the *structure* of the database, the *data* inside it, *reading* that data, *permissions*, or *transactions*. Knowing the families gives you a mental map of the whole language — every statement you ever run belongs to exactly one of them.

| Family | Full name | Acts on | Commands |
|--------|-----------|---------|----------|
| **DDL** | Data Definition Language | structure (schema) | `CREATE`, `ALTER`, `DROP`, `TRUNCATE` |
| **DML** | Data Manipulation Language | rows (data) | `INSERT`, `UPDATE`, `DELETE` |
| **DQL** | Data Query Language | reading data | `SELECT` |
| **DCL** | Data Control Language | permissions | `GRANT`, `REVOKE` |
| **TCL** | Transaction Control Language | transactions | `COMMIT`, `ROLLBACK`, `SAVEPOINT` |

(The correct spellings: *Definition*, not "Defination"; *Transaction*, not "Transactioin".)

## DDL — Data Definition Language

DDL commands **define the schema** — the design of databases and tables — not the data inside them.

- `CREATE` — make a new database, table, view, or index.
- `ALTER` — change an existing table's structure (add/drop/modify columns).
- `DROP` — delete an object entirely (table gone, data gone).
- `TRUNCATE` — empty a table of all rows, keeping the structure.

```sql
CREATE TABLE students (id INT PRIMARY KEY, name VARCHAR(50));
ALTER TABLE students ADD email VARCHAR(100);
TRUNCATE TABLE students;
DROP TABLE students;
```

Covered in depth in **chapter 04**.

## DML — Data Manipulation Language

DML commands **manipulate the rows** inside tables.

- `INSERT` — add new rows.
- `UPDATE` — change existing rows.
- `DELETE` — remove rows.

```sql
INSERT INTO students (id, name) VALUES (1, 'Aftab');
UPDATE students SET name = 'Ali' WHERE id = 1;
DELETE FROM students WHERE id = 1;
```

Covered in depth in **chapter 05**.

## DQL — Data Query Language

DQL is a family of one: **`SELECT`**, the command for querying (reading) data. It never changes anything — but it is easily the command you will write most, with the richest set of clauses (`WHERE`, `ORDER BY`, `GROUP BY`, joins, subqueries...).

```sql
SELECT name, marks FROM students WHERE marks > 80;
```

Some books fold `SELECT` into DML; treating it as its own family (DQL) is common and arguably cleaner, since it reads rather than manipulates.

Covered in depth in **chapter 06**.

## DCL — Data Control Language

DCL commands **control permissions** — who is allowed to do what.

- `GRANT` — give a user privileges.
- `REVOKE` — take privileges away.

```sql
GRANT SELECT, INSERT ON collage.students TO 'app_user'@'localhost';
REVOKE INSERT ON collage.students FROM 'app_user'@'localhost';
```

As an application developer you run these rarely (a DBA usually manages them), but the principle matters: your app's database user should have **only the privileges it needs** — a web app rarely needs `DROP`.

## TCL — Transaction Control Language

TCL commands manage **transactions**: groups of statements that succeed or fail *as one unit*.

- `COMMIT` — make all changes since the transaction began permanent.
- `ROLLBACK` — undo all changes since the transaction began.
- `SAVEPOINT` — set a named marker you can roll back to without abandoning the whole transaction.

```sql
START TRANSACTION;
UPDATE accounts SET balance = balance - 500 WHERE id = 1;
UPDATE accounts SET balance = balance + 500 WHERE id = 2;
COMMIT;   -- both updates become permanent together
```

If the second `UPDATE` failed, `ROLLBACK;` would undo the first — no money vanishes. The classic bank-transfer example is exactly why transactions exist: **either both sides happen, or neither does**.

```sql
START TRANSACTION;
DELETE FROM students WHERE city = 'Lahore';
SAVEPOINT after_delete;
UPDATE students SET marks = 0;      -- oops, forgot the WHERE
ROLLBACK TO after_delete;           -- undo the update, keep the delete
COMMIT;
```

## How the families interact

A key practical difference in MySQL:

- **DML** statements happen inside a transaction — with autocommit off (or inside `START TRANSACTION`) they can be **rolled back**.
- **DDL** statements (`CREATE`, `ALTER`, `DROP`, `TRUNCATE`) cause an **implicit commit** — they end any open transaction and **cannot be rolled back**. This is why `TRUNCATE` (DDL) is more dangerous than `DELETE` (DML).

## Common pitfalls

- **Thinking `TRUNCATE` is DML because it "deletes data".** It is DDL: it drops and recreates the table internally, implicitly commits, and can't be rolled back.
- **Forgetting that MySQL autocommits by default.** Every DML statement commits immediately unless you open a transaction with `START TRANSACTION` (or `SET autocommit = 0`). `ROLLBACK` after an autocommitted `DELETE` does nothing.
- **Granting your app user everything.** `GRANT ALL` is convenient in development and a liability in production.
