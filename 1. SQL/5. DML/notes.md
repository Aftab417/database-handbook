# 05 — DML: Inserting, Updating, Deleting

**DML (Data Manipulation Language)** works on the *rows* inside tables: `INSERT` adds them, `UPDATE` changes them, `DELETE` removes them. Structure stays untouched — that's DDL (chapter 04).

Practice table used throughout this chapter:

```sql
CREATE DATABASE IF NOT EXISTS collage;
USE collage;

CREATE TABLE IF NOT EXISTS students (
    id INT PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE,
    marks INT NOT NULL,
    city VARCHAR(50)
);
```

## INSERT — adding rows

### Naming the columns (preferred)

```sql
INSERT INTO students (id, name, email, marks, city)
VALUES (1, 'Aftab', 'aftab@gmail.com', 99, 'Islamabad');
```

The value list must match the column list in **count and order**. Columns you leave out get their `DEFAULT` (or `NULL` if allowed).

### Without a column list

```sql
INSERT INTO students
VALUES (2, 'Ali', 'ali@gmail.com', 98, 'Lahore');
```

This form requires a value for **every column, in table-definition order**. It is fragile: add or reorder a column later and this statement breaks or, worse, puts values in the wrong columns. Prefer the explicit column list.

### Multiple rows at once

One statement, rows separated by commas — note the comma placement carefully (each row is a complete parenthesized tuple, with commas *between* tuples):

```sql
INSERT INTO students (id, name, email, marks, city)
VALUES
(3, 'Kashif', 'kashif@gmail.com', 96, 'Lahore'),
(4, 'Zakria', 'zakria@gmail.com', 94, 'Lahore'),
(5, 'Taha',   'taha@gmail.com',   92, 'Islamabad');
```

Multi-row inserts are much faster than many single-row inserts (one round trip, one statement to parse).

## UPDATE — changing rows

```sql
-- update a single column
UPDATE students
SET marks = 94
WHERE name = 'Taha';

-- update multiple columns (comma-separated in one SET)
UPDATE students
SET marks = 100, city = 'Karachi'
WHERE id = 4;
```

The `WHERE` clause decides **which rows** get updated. Every row matching the condition changes — and if you omit `WHERE`, **every row in the table** changes:

```sql
UPDATE students SET marks = 0;   -- all students now have 0 marks. No undo.
```

You can also compute the new value from the old one:

```sql
UPDATE students
SET marks = marks + 5
WHERE city = 'Lahore';   -- 5 bonus marks for every Lahore student
```

## DELETE — removing rows

```sql
-- delete specific rows
DELETE FROM students
WHERE id = 3;

-- delete ALL rows (table structure remains)
DELETE FROM students;
```

Same rule as `UPDATE`: the `WHERE` clause is what stands between you and wiping the table.

**`DELETE` vs `TRUNCATE`:** both can empty a table, but `DELETE` is DML — it works row by row, honors `WHERE`, and can be rolled back inside a transaction. `TRUNCATE` is DDL — always all rows, faster, resets `AUTO_INCREMENT`, and cannot be rolled back. Full comparison table in chapter 04.

## The golden habit: WHERE first, verify with SELECT

Before running any destructive statement, run a `SELECT` with the **same WHERE clause** and check the rows it returns are exactly the ones you intend to touch:

```sql
SELECT * FROM students WHERE city = 'Lahore';   -- 1. look
DELETE  FROM students WHERE city = 'Lahore';    -- 2. then leap
```

For anything risky on real data, wrap it in a transaction so you get an undo button:

```sql
START TRANSACTION;
UPDATE students SET marks = marks + 5 WHERE city = 'Lahore';
SELECT * FROM students;   -- inspect the result
ROLLBACK;                 -- undo it -- or COMMIT; to keep it
```

## Common pitfalls

- **Missing `WHERE`.** `UPDATE students SET marks = 0;` and `DELETE FROM students;` hit *every* row. This is the classic career-limiting SQL mistake. MySQL Workbench ships with *safe update mode* on (error 1175) precisely to block `UPDATE`/`DELETE` without a key-based `WHERE` — if you hit that error, the fix is usually to write a better `WHERE`, not to disable the mode.
- **Malformed multi-row inserts.** Every row tuple must be complete and comma-separated: `(...), (...), (...);`. A comma *inside* the wrong place — `(4, 'Zakria', 'zakria@gmail.com', 94), 'Lahore'` — is a syntax error because `'Lahore'` fell outside the parentheses.
- **Value count mismatch.** "Column count doesn't match value count" means one of your tuples has too few or too many values for the column list.
- **Duplicate keys.** Inserting an `id` or `email` that already exists violates `PRIMARY KEY`/`UNIQUE` and the whole statement fails — in a multi-row insert, *none* of the rows are inserted.
- **Quoting numbers.** `marks = '99'` works in MySQL (it coerces), but write numbers unquoted — the coercion can hide bugs and kill index usage in comparisons.

## Try it

1. Recreate the `students` table and insert the five rows from this chapter using one multi-row `INSERT`.
2. Give every Islamabad student +3 marks with a single `UPDATE`.
3. Inside a transaction, delete all Lahore students, `SELECT` to confirm, then `ROLLBACK` and confirm they're back.
