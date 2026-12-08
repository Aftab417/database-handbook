# 10 — Subqueries

A **subquery** is a `SELECT` nested inside another statement. The inner query runs first (conceptually), and the outer query uses its result — as a **single value**, as a **list of values**, or as a **whole table**. Chapter 06 smuggled one in already ("students above the average"): the question needs *two passes* over the data — one to compute the average, one to filter with it — and that is exactly when subqueries shine.

## The worked dataset

The `students` table from chapter 06, plus an `enrollments` table. The loose ends matter again: **Kashif and Zakria have no enrollments**, and Aftab has two.

```sql
CREATE TABLE students (
    id INT PRIMARY KEY,
    name VARCHAR(20) NOT NULL,
    email VARCHAR(30) UNIQUE,
    marks INT NOT NULL,
    city VARCHAR(20)
);

INSERT INTO students(id, name, email, marks, city)
VALUES
(1, 'Aftab', 'aftab@gmail.com', 100, 'Islamabad'),
(2, 'Ali', 'ali@gmail.com', 96, 'Karachi'),
(3, 'Kashif', 'kashif@gmail.com', 81, 'Lahore'),
(4, 'Zakria', 'zakria@gmail.com', 78, 'Lahore'),
(5, 'Taha', 'taha@gmail.com', 92, 'Islamabad');

CREATE TABLE enrollments (
    student_id INT,
    course_name VARCHAR(30),
    FOREIGN KEY (student_id) REFERENCES students(id)
);

INSERT INTO enrollments(student_id, course_name)
VALUES (1, 'Python'), (1, 'Databases'), (2, 'Python'), (5, 'Databases');
```

## Scalar subqueries — one value

The inner query returns **exactly one row, one column**, and the outer query uses it like a literal:

```sql
SELECT name, marks
FROM students
WHERE marks > (SELECT AVG(marks) FROM students);
```

| name | marks |
|-------|-------|
| Aftab | 100 |
| Ali | 96 |
| Taha | 92 |

The average is 89.4, so three students clear it. You could not write `WHERE marks > AVG(marks)` directly — aggregate functions are not allowed in `WHERE` (they run *after* row filtering), so the subquery is the standard workaround.

If a scalar subquery returns more than one row, MySQL throws *"Subquery returns more than 1 row"* — use `IN`, `ANY`, or `LIMIT 1` instead.

## IN / NOT IN — a list of values

When the inner query returns **many rows of one column**, compare against the list with `IN`:

```sql
SELECT name
FROM students
WHERE id IN (SELECT student_id FROM enrollments);      -- Aftab, Ali, Taha

SELECT name
FROM students
WHERE id NOT IN (SELECT student_id FROM enrollments);  -- Kashif, Zakria
```

**The `NOT IN` NULL trap:** if the inner query returns even one `NULL`, `NOT IN` returns **zero rows** — `id NOT IN (1, 2, NULL)` is never true because SQL cannot prove the id differs from the unknown value. Either filter with `WHERE student_id IS NOT NULL` in the subquery, or use `NOT EXISTS`, which does not have this problem.

## Correlated subqueries — inner query per outer row

A **correlated** subquery references a column of the outer query (`s.city` below), so it cannot run once up front — it conceptually re-runs **for every outer row**:

```sql
SELECT name, city, marks
FROM students s
WHERE marks > (
    SELECT AVG(marks) FROM students WHERE city = s.city
);
```

| name | city | marks |
|--------|-----------|-------|
| Aftab | Islamabad | 100 |
| Kashif | Lahore | 81 |

Each student is compared against *their own city's* average (Islamabad 96, Karachi 96, Lahore 79.5). Kashif's 81 beats Lahore's average even though it is below the overall one — a question a plain `WHERE` cannot ask.

## EXISTS — does a matching row exist?

`EXISTS` is true as soon as the inner query finds **one row**; what the row contains is irrelevant, hence the conventional `SELECT 1`:

```sql
SELECT name
FROM students s
WHERE EXISTS (
    SELECT 1 FROM enrollments e WHERE e.student_id = s.id
);
```

Same result as the `IN` version (Aftab, Ali, Taha). `NOT EXISTS` gives the unenrolled students — and unlike `NOT IN`, it is safe when the inner column can be `NULL`. For "is there at least one related row?" questions, `EXISTS` states the intent most directly.

## Subquery in FROM — derived tables

A subquery in the `FROM` clause acts as a **temporary table** (a *derived table*) that the outer query selects from. MySQL requires it to have an **alias**:

```sql
SELECT city, avg_marks
FROM (
    SELECT city, AVG(marks) AS avg_marks
    FROM students
    GROUP BY city
) AS city_avg
WHERE avg_marks >= 90;
```

| city | avg_marks |
|-----------|-----------|
| Islamabad | 96.0 |
| Karachi | 96.0 |

Useful when you want to filter or join on an **aggregated result** — the inner query builds the summary, the outer query treats it like any other table. (Chapter 09's views are essentially derived tables with a saved name.)

## Subqueries vs JOINs

Many questions can be written either way — "enrolled students" as `IN (subquery)` or as an `INNER JOIN` + `DISTINCT`. How to choose:

| Situation | Prefer |
|-----------|--------|
| you need **columns from both** tables in the output | JOIN |
| you only need the other table for **filtering** (yes/no) | subquery (`IN` / `EXISTS`) |
| comparing rows against an **aggregate** (average, max) | subquery |
| the JOIN would duplicate rows and force `DISTINCT` | `EXISTS` |

MySQL 8's optimizer rewrites many subqueries into joins internally anyway — write the version that reads most clearly, and check with `EXPLAIN` (chapter 12) if performance matters.

## Common pitfalls

- **Scalar position, multi-row subquery.** `WHERE marks = (SELECT marks FROM students)` errors the moment the inner query returns two rows. Use `IN` when many values are possible.
- **`NOT IN` with NULLs** silently returns nothing. Prefer `NOT EXISTS`, or add `IS NOT NULL` inside the subquery.
- **Forgetting the derived-table alias.** `SELECT * FROM (SELECT ...)` fails with *"Every derived table must have its own alias"* — add `AS something`.
- **Correlated subqueries on big tables.** Re-running the inner query per row is expensive; if it is slow, rewrite as a JOIN against a grouped derived table.
- **Selecting the wrong column in the subquery.** `WHERE id IN (SELECT course_name ...)` compares ids against course names — no error, just an empty (or nonsense) result. Match the compared columns deliberately.

## Try it

1. Build the dataset, then find the students whose marks are below the overall average (mirror of the first example).
2. List each course name with the number of enrolled students, using a derived table instead of a plain `GROUP BY` on the join.
3. Write "students with no enrollments" three ways — `NOT IN`, `NOT EXISTS`, and `LEFT JOIN ... IS NULL` (chapter 08) — and confirm all three agree.
4. Insert `(NULL, 'Maths')` into `enrollments`, re-run your `NOT IN` version, and watch it break. Fix it with `NOT EXISTS`.
