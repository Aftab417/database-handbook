# 09 — Views

A **view** is a named, saved query that behaves like a **virtual table**. It stores no data of its own — every time you query the view, the database runs the underlying `SELECT` against the real tables, so a view is always as fresh as the data beneath it.

## Setup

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

INSERT INTO students (id, name, email, marks, city)
VALUES
(1, 'Aftab',  'aftab@gmail.com',  99, 'Islamabad'),
(2, 'Ali',    'ali@gmail.com',    98, 'Lahore'),
(3, 'Kashif', 'kashif@gmail.com', 96, 'Lahore'),
(4, 'Zakria', 'zakria@gmail.com', 94, 'Lahore'),
(5, 'Taha',   'taha@gmail.com',   92, 'Islamabad');
```

## Creating a view

```sql
CREATE VIEW student_scores AS
SELECT name, marks
FROM students;
```

(The original notes named the view `student` next to a table `students` — legal, but a one-letter difference between a table and a view is asking for confusion. Give views descriptive names; a common convention is a prefix or suffix like `v_` or `_view`.)

## Querying a view

A view is queried **exactly like a table** — filter it, sort it, join it, aggregate it:

```sql
SELECT * FROM student_scores;

SELECT * FROM student_scores
WHERE marks > 95;
```

| name | marks |
|--------|-------|
| Aftab | 99 |
| Ali | 98 |
| Kashif | 96 |

Views also show up in `SHOW TABLES;` (use `SHOW FULL TABLES;` to see which entries are views vs base tables).

## Why use views?

- **Simplify complex queries.** Wrap a hairy five-table join with grouping into a view once; afterwards everyone writes `SELECT ... FROM enrollment_summary` instead of re-deriving the join.
- **Security / limited exposure.** Grant a user access to a view that omits sensitive columns (no `email`, no salary) instead of to the base table. The view above exposes only `name` and `marks`.
- **A stable interface.** If the base tables get restructured, you can often rewrite the view to preserve its old shape, and querying code keeps working.
- **Consistent business definitions.** Define "active student" or "net revenue" once, in one view, rather than five slightly different ways across the codebase.

A more realistic example using chapter 08's tables:

```sql
CREATE VIEW class_summary AS
SELECT c.class_name, COUNT(s.student_id) AS total_students
FROM class c
LEFT JOIN student s ON s.class_id = c.class_id
GROUP BY c.class_name;

SELECT * FROM class_summary;
```

## Changing and removing views

```sql
CREATE OR REPLACE VIEW student_scores AS      -- redefine (create if missing, replace if present)
SELECT name, marks, city
FROM students;

ALTER VIEW student_scores AS                  -- redefine an existing view
SELECT name, marks
FROM students;

DROP VIEW student_scores;
DROP VIEW IF EXISTS student_scores;
```

`CREATE OR REPLACE VIEW` is the most script-friendly form — re-runnable like `CREATE TABLE IF NOT EXISTS`.

## Views are live, and sometimes updatable

Because the view stores no data, changes to the base table appear in the view instantly:

```sql
UPDATE students SET marks = 100 WHERE name = 'Taha';
SELECT * FROM student_scores WHERE name = 'Taha';   -- shows 100
```

The reverse can also work. A **simple** view (one base table; no `DISTINCT`, aggregates, `GROUP BY`, `UNION`, etc.) is *updatable* — `INSERT`/`UPDATE`/`DELETE` on the view modify the base table:

```sql
UPDATE student_scores SET marks = 95 WHERE name = 'Kashif';  -- updates students
```

Views with aggregation or joins across groups are read-only. For updatable, filtered views, `WITH CHECK OPTION` stops writes that would fall outside the view's own `WHERE`:

```sql
CREATE VIEW lahore_students AS
SELECT id, name, marks, city FROM students
WHERE city = 'Lahore'
WITH CHECK OPTION;

UPDATE lahore_students SET city = 'Karachi' WHERE id = 2;  -- rejected: row would leave the view
```

## View vs table

| | Base table | View |
|---|-----------|------|
| Stores data | yes | no — just a saved query |
| Freshness | is the source | recomputed on every query |
| Created with | `CREATE TABLE` | `CREATE VIEW ... AS SELECT` |
| Writable | yes | only if the view is simple |
| Cost of querying | direct | runs the underlying SELECT each time |

## Common pitfalls

- **Expecting views to be faster.** A plain MySQL view is *not* precomputed — it re-runs its query every time. If the underlying query is slow, the view is slow. (Some other DBMSs offer *materialized* views that do store results; MySQL has no built-in ones — the workaround is a summary table you refresh yourself.)
- **Shadow-naming.** A view named almost identically to its base table (`student` vs `students`) will eventually make someone query the wrong one.
- **Stacking views on views.** Each layer hides a query; three layers deep, nobody can tell why the query is slow. Keep view definitions shallow.
- **Assuming all views are writable.** Anything with `GROUP BY`, `DISTINCT`, aggregates, or `UNION` is read-only.
- **Multi-row INSERT punctuation** (from the original notes): the row list ends with a semicolon, not a trailing comma — `(...), (...);`.

## Try it

1. Create `student_scores`, query it with a `WHERE`, and confirm `SHOW FULL TABLES;` marks it as a VIEW.
2. Update a student's marks in the base table and re-query the view to see the change appear.
3. Create `lahore_students` with `WITH CHECK OPTION`, then try to `UPDATE` a row's city to 'Karachi' through it and read the error.
4. Build `class_summary` from chapter 08's data and check the zero-student class shows up with 0.
