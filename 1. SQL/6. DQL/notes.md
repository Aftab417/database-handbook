# 06 — DQL: Querying with SELECT

**DQL (Data Query Language)** is the `SELECT` statement — the command for reading data. It never modifies anything, but it has the most moving parts of any SQL statement, so this is the longest chapter in Part I.

Practice data:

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
(1, 'Aftab',  'aftab@gmail.com',  100, 'Islamabad'),
(2, 'Ali',    'ali@gmail.com',     96, 'Karachi'),
(3, 'Kashif', 'kashif@gmail.com',  81, 'Lahore'),
(4, 'Zakria', 'zakria@gmail.com',  78, 'Lahore'),
(5, 'Taha',   'taha@gmail.com',    92, 'Islamabad');
```

## Basic SELECT

```sql
SELECT * FROM students;               -- all columns, all rows
SELECT id, name, marks FROM students; -- specific columns
```

`*` is fine for exploring; in application code, name the columns — it's faster, stable when the table changes, and documents intent.

## DISTINCT — removing duplicates

```sql
SELECT DISTINCT city FROM students;
```

| city |
|-----------|
| Islamabad |
| Karachi |
| Lahore |

## WHERE — filtering rows

```sql
SELECT * FROM students WHERE marks > 80;
SELECT * FROM students WHERE city = 'Lahore';
SELECT * FROM students WHERE marks > 80 AND city = 'Islamabad';
SELECT * FROM students WHERE marks <= 90 OR city != 'Karachi';
SELECT * FROM students WHERE marks BETWEEN 80 AND 90;          -- inclusive on both ends
SELECT * FROM students WHERE city IN ('Lahore', 'Karachi');
SELECT * FROM students WHERE city NOT IN ('Lahore', 'Karachi');
SELECT * FROM students WHERE name LIKE 'A%';                   -- pattern matching
```

Operators: `=`, `!=` (or `<>`), `<`, `<=`, `>`, `>=`, combined with `AND`, `OR`, `NOT` (use parentheses when mixing `AND`/`OR` — `AND` binds tighter).

**`LIKE` wildcards:** `%` matches any run of characters (including none), `_` matches exactly one.

| Pattern | Matches |
|---------|---------|
| `'A%'` | starts with A (Aftab, Ali) |
| `'%a'` | ends with a (Zakria, Taha) |
| `'%sh%'` | contains "sh" (Kashif) |
| `'_li'` | exactly 3 chars ending in "li" (Ali) |

**NULL needs special treatment:** `WHERE city = NULL` never matches anything — use `IS NULL` / `IS NOT NULL`.

## ORDER BY — sorting

```sql
SELECT * FROM students ORDER BY city ASC;    -- ascending (ASC is the default)
SELECT * FROM students ORDER BY marks DESC;  -- descending
SELECT * FROM students ORDER BY city ASC, marks DESC;  -- tie-break with a second key
```

## LIMIT — capping the row count

```sql
SELECT * FROM students LIMIT 3;            -- first 3 rows
SELECT * FROM students LIMIT 2 OFFSET 3;   -- skip 3, take 2 (rows 4-5)
```

`LIMIT n OFFSET m` is the classic pagination pattern (page *p* with page size *n*: `OFFSET (p-1)*n`). Always pair `LIMIT` with `ORDER BY` — without an explicit order, "first 3 rows" is not guaranteed to be the same rows every time.

## Aggregate functions

Aggregates collapse many rows into one value:

```sql
SELECT COUNT(*) FROM students;               -- 5     (number of rows)
SELECT SUM(marks) FROM students;             -- 447
SELECT AVG(marks) FROM students;             -- 89.4
SELECT MIN(marks), MAX(marks) FROM students; -- 78, 100
```

`COUNT(*)` counts rows; `COUNT(column)` counts rows where that column is **not NULL**.

## GROUP BY — one row per group

`GROUP BY` splits the rows into groups and applies aggregates *per group*:

```sql
SELECT city, COUNT(*) AS total_students, AVG(marks) AS avg_marks
FROM students
GROUP BY city;
```

| city | total_students | avg_marks |
|-----------|----------------|-----------|
| Islamabad | 2 | 96.0 |
| Karachi | 1 | 96.0 |
| Lahore | 2 | 79.5 |

Rule: every column in the `SELECT` list must be either **grouped by** or **inside an aggregate**. `SELECT city, name, COUNT(*) ... GROUP BY city` is invalid — which `name` would represent the whole group?

## HAVING — filtering groups

`WHERE` filters **rows** (before grouping); `HAVING` filters **groups** (after grouping):

```sql
SELECT city, COUNT(*) AS total_students
FROM students
GROUP BY city
HAVING COUNT(*) >= 2;
```

| city | total_students |
|-----------|----------------|
| Islamabad | 2 |
| Lahore | 2 |

## Aliases with AS

`AS` renames columns (in the output) or tables (for shorter references). Aliases in a list are comma-separated:

```sql
SELECT name AS username,
       marks AS grade,
       city AS hometown
FROM students AS s;
```

`AS` is optional (`students s` works), but writing it out is clearer. Table aliases become essential in JOINs (chapter 08).

## Subqueries (nested SELECT)

A query inside a query. The inner query runs first; its result feeds the outer one:

```sql
SELECT name, marks
FROM students
WHERE marks > (SELECT AVG(marks) FROM students);   -- above-average students
```

| name | marks |
|-------|-------|
| Aftab | 100 |
| Ali | 96 |
| Taha | 92 |

This is the fix for a common beginner error: `WHERE marks > AVG(marks)` is **invalid** — aggregates can't appear in `WHERE`, so you compute the average in a subquery (or use `HAVING` when filtering groups).

## Set operations

Combine result sets of two queries with matching column counts/types:

- `UNION` — combines rows, removes duplicates
- `UNION ALL` — combines rows, keeps duplicates (faster)
- `INTERSECT` — rows common to both (MySQL 8.0.31+)
- `EXCEPT` — rows in the first but not the second (MySQL 8.0.31+)

```sql
SELECT city FROM students
UNION
SELECT city FROM teachers;
```

On older MySQL versions, `INTERSECT` is typically emulated with an `INNER JOIN` or `IN` subquery.

## Clause order: written vs executed

You must **write** clauses in this order:

```sql
SELECT ... FROM ... WHERE ... GROUP BY ... HAVING ... ORDER BY ... LIMIT ...
```

But MySQL logically **executes** them roughly as: `FROM` → `WHERE` → `GROUP BY` → `HAVING` → `SELECT` → `ORDER BY` → `LIMIT`. This explains two classic surprises: `WHERE` can't see column aliases (they don't exist yet), while `ORDER BY` can.

## Common pitfalls

- **Missing semicolons / commas.** Each statement ends with `;`; items in a `SELECT` list are comma-separated — forgetting the comma makes the next name silently become an *alias* (`SELECT marks city` shows marks under the header "city").
- **Aggregates in `WHERE`.** Use a subquery, or `HAVING` for group filters.
- **`HAVING` without `GROUP BY` as a row filter.** If you're not aggregating, the filter belongs in `WHERE`.
- **`LIMIT` without `ORDER BY`** gives an arbitrary, unstable subset.
- **`= NULL`.** Always `IS NULL`.

## Try it

1. List the top 2 students by marks, highest first.
2. For each city, show the highest mark, but only for cities whose *average* is above 85.
3. Find students whose marks are below the overall average, using a subquery.
