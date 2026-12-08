# 04 — DDL: Creating and Changing Tables

**DDL (Data Definition Language)** defines the database schema — creating databases and tables, changing table structure, and removing them. DDL is about the *containers*; the data inside them is DML's job (chapter 05).

## Database-level commands

```sql
CREATE DATABASE company;                 -- create a database named 'company'
CREATE DATABASE IF NOT EXISTS company;   -- create only if it doesn't exist (no error if it does)

SHOW DATABASES;                          -- list all databases on the server

USE company;                             -- make 'company' the active database

DROP DATABASE company;                   -- delete the database and everything in it
DROP DATABASE IF EXISTS company;         -- delete only if it exists (no error if it doesn't)
```

Two spellings to burn in (both are common first-week errors):

- It is `SHOW DATABASES;` (plural) — `SHOW DATABASE;` is a syntax error.
- It is `USE company;` — there is **no** `USE DATABASE company;`.

The `IF NOT EXISTS` / `IF EXISTS` guards make scripts **re-runnable**: without them, running a setup script twice fails on the first `CREATE`.

## Creating tables

General shape:

```sql
CREATE TABLE table_name (
    column_name1 datatype constraints,
    column_name2 datatype constraints,
    ...
);
```

A realistic example:

```sql
CREATE TABLE students (
    id INT AUTO_INCREMENT PRIMARY KEY,        -- unique identifier, generated automatically
    name VARCHAR(50) NOT NULL,                -- cannot be empty
    email VARCHAR(100) UNIQUE,                -- no two rows may share a value
    age INT CHECK (age >= 16),                -- validation rule
    admission_date DATE DEFAULT (CURRENT_DATE),  -- default value if none given
    class_id INT,
    FOREIGN KEY (class_id) REFERENCES classes(id)  -- relationship (chapter 07)
);

CREATE TABLE IF NOT EXISTS students ( ... );  -- guarded version

SHOW TABLES;          -- list tables in the active database
DESCRIBE students;    -- show the table's columns, types, and constraints
```

Note the parentheses in `DEFAULT (CURRENT_DATE)` — for a `DATE` column MySQL (8.0.13+) requires the default to be written as an expression. (`TIMESTAMP` columns may use bare `DEFAULT CURRENT_TIMESTAMP`.)

## Constraints

Constraints are **rules the DBMS enforces on every insert and update** — bad data is rejected before it ever lands in the table.

| Constraint | Meaning |
|------------|---------|
| `PRIMARY KEY` | Uniquely identifies each row; implies `NOT NULL` + `UNIQUE`; one per table |
| `AUTO_INCREMENT` | MySQL generates the next integer automatically (used with the primary key) |
| `NOT NULL` | Column must always have a value |
| `UNIQUE` | No two rows may have the same value (NULLs are allowed and don't conflict) |
| `CHECK (condition)` | Value must satisfy the condition (enforced since MySQL 8.0.16) |
| `DEFAULT value` | Value used when the insert doesn't supply one |
| `FOREIGN KEY` | Value must exist in the referenced table (chapter 07) |

**`PRIMARY KEY` vs `UNIQUE`:** a table has exactly one primary key (its identity), but may have many `UNIQUE` columns (`email`, `phone`, `username`). `UNIQUE` columns can also hold `NULL`; the primary key never can.

## Changing tables: ALTER

`ALTER TABLE` changes structure after creation:

```sql
ALTER TABLE students ADD gender VARCHAR(10);          -- add a column

ALTER TABLE students DROP COLUMN age;                 -- remove a column (and its data)

ALTER TABLE students RENAME COLUMN name TO username;  -- rename a column (MySQL 8.0+)

ALTER TABLE students MODIFY age SMALLINT;             -- change a column's data type

RENAME TABLE students TO learners;                    -- rename the whole table
```

Notes:

- `RENAME COLUMN old TO new` needs MySQL 8.0+. On older MySQL you must use `ALTER TABLE students CHANGE name username VARCHAR(50);` — `CHANGE` renames *and* requires restating the full type.
- `MODIFY` **replaces the whole column definition**, so restate everything you want to keep: `MODIFY age SMALLINT NOT NULL` — a bare `MODIFY age SMALLINT` silently drops a previous `NOT NULL`.
- Narrowing a type (e.g. `VARCHAR(100)` to `VARCHAR(20)`) fails or truncates if existing data doesn't fit.

## Emptying and removing tables

```sql
TRUNCATE TABLE students;        -- delete ALL rows; table structure remains
DROP TABLE students;            -- delete the table entirely (structure + data)
DROP TABLE IF EXISTS students;  -- guarded version
```

### TRUNCATE vs DELETE vs DROP

| | `DELETE FROM t;` | `TRUNCATE TABLE t;` | `DROP TABLE t;` |
|---|---|---|---|
| Family | DML | DDL | DDL |
| Removes | rows (can filter with `WHERE`) | all rows, always | the table itself |
| Table still exists? | yes | yes | no |
| Can `ROLLBACK`? | yes (in a transaction) | no (implicit commit) | no (implicit commit) |
| Resets `AUTO_INCREMENT`? | no | yes | n/a |
| Speed on big tables | slow (row by row) | fast (drop + recreate) | fast |

## Common pitfalls

- **`SHOW DATABASE` / `USE DATABASE x`** — wrong; it's `SHOW DATABASES;` and `USE x;`.
- **Running DDL casually in production.** `DROP` and `TRUNCATE` implicitly commit and cannot be rolled back. There is no undo — only restoring from backup.
- **`ALTER ... RENAME name TO username`** — for a *column* the keyword `COLUMN` is required: `RENAME COLUMN name TO username`. Without `COLUMN`, `ALTER TABLE x RENAME TO y` renames the *table*.
- **Losing constraints with `MODIFY`.** Restate `NOT NULL`, `DEFAULT`, etc. every time, because `MODIFY` rewrites the entire column definition.
- **Typo watch:** *constraints* (not "constriants"), *DESCRIBE* (not "describle"), *learners* (not "lerners").

## Try it

1. Create a scratch database, `USE` it, and create the `students` table above (you'll need a stub `classes` table first, or drop the `FOREIGN KEY` line for now).
2. `DESCRIBE students;` and read every row of the output.
3. Try inserting a student with `age = 12` and watch the `CHECK` constraint reject it.
4. Add a column, rename it, change its type, then `TRUNCATE` and finally `DROP` the table.
